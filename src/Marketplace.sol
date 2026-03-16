// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "src/interface/IERC4907.sol";
import "src/PropertyNFT.sol";

contract Marketplace {
    address public ownerMarketplaceAddress;

    PropertyNFT public properties;

    struct Rental {
        address renterNft;
        uint256 startDate;
        uint256 endDate;
        uint256 price;
        uint256 hoursForCheckIn;
        bool checkedIn;
    }

    mapping(uint256 => bool) public isNftListed;

    mapping(uint256 => address) public ownerNft;

    mapping(uint256 => uint256) public pricePerDay;

    mapping(uint256 => uint256) public hoursToCheckIn;

    mapping(uint256 => Rental[]) public rentalTokenId;

    constructor(address nft, address marketplaceAddress) {
        properties = PropertyNFT(nft);
        ownerMarketplaceAddress = marketplaceAddress;
    }

    event NFTListed(address indexed owner, address indexed newOwner, uint256 tokenId, uint256 price);

    event NFTDelisted(address indexed owner, uint256 tokenId);

    event updatePrice(uint256 indexed tokenId, uint256 indexed newPrice);

    event updateHours(uint256 indexed tokenId, uint256 indexed newHours);

    event NFTRented(
        uint256 indexed tokenId,
        address indexed renter,
        uint256 indexed numberOfDays,
        uint256 totalPrice,
        uint256 startDate,
        uint256 endDate
    );

    event NFTCheckIn(uint256 indexed tokenId, address indexed renter, uint256 startDate, uint256 endDate);

    event NFTCheckOut(uint256 indexed tokenId, address indexed renter, uint256 startDate, uint256 endDate);

    event NFTCancel(uint256 indexed tokenId, address indexed renter, uint256 startDate, uint256 endDate);

    function listNftOnMarketplace(uint256 tokenId, uint256 price, uint256 hoursForCheckIn) public {
        require(!isNftListed[tokenId], "NFT with this tokenId is already listed on marketplace");

        isNftListed[tokenId] = true;
        ownerNft[tokenId] = msg.sender;
        pricePerDay[tokenId] = price;
        hoursToCheckIn[tokenId] = hoursForCheckIn;
        properties.transferFrom(msg.sender, address(this), tokenId);

        emit NFTListed(msg.sender, address(this), tokenId, price);
    }

    function delistNftFromMarketplace(uint256 tokenId) public {
        require(isNftListed[tokenId] == true, "NFT with this tokenId is not listed on marketplace");
        require(ownerNft[tokenId] == msg.sender, "Must be owner to delist a NFT");

        isNftListed[tokenId] = false;
        ownerNft[tokenId] = address(0);
        pricePerDay[tokenId] = 0;
        hoursToCheckIn[tokenId] = 0;

        properties.transferFrom(address(this), msg.sender, tokenId);
        emit NFTDelisted(msg.sender, tokenId);
    }

    function updatePricePerDay(uint256 tokenId, uint256 newPrice) public {
        require(ownerNft[tokenId] == msg.sender, "Update price per day.");

        pricePerDay[tokenId] = newPrice;

        emit updatePrice(tokenId, newPrice);
    }

    function updateHoursToCheckIn(uint256 tokenId, uint256 newHours) public {
        require(ownerNft[tokenId] == msg.sender, "Update hours to checkIn");

        hoursToCheckIn[tokenId] = newHours;

        emit updateHours(tokenId, newHours);
    }


    /*
       function rental(uint256 tokenId, uint64 numberOfDays) public payable  {
            require(isNFTListed[tokenId], "NFT is not list on marketplace");
            require(proprieties.userOf(tokenId) == address(0), "NFT is already rented");
            require(msg.sender != ownerNFT[tokenId], "Owner can't rent their own NFT");

            uint256 totalPrice = pricePerDay[tokenId] * (uint256(numberOfDays));
            require(msg.value == totalPrice, "Not enough money");

            uint64 expires = uint64(block.timestamp + numberOfDays * 1 days);
            renterNFT[tokenId] = msg.sender;
            proprieties.setUser(tokenId, msg.sender, expires);

            //payable(ownerNFT[tokenId]).transfer(totalPrice); //trebuie sa ramana in platforma pana la check-out

            saveOnMarketplace[tokenId] = totalPrice;

            emit NFTRented(
                    tokenId,
                    msg.sender,
                    numberOfDays,
                    totalPrice,
                    expires
            );
       }
       */

    function isAvailableForRent(uint256 tokenId, uint256 startDate, uint256 endDate) public view returns (bool) {
        Rental[] storage listRentals = rentalTokenId[tokenId];
        for (uint256 i = 0; i < listRentals.length; i++) {
            if (listRentals[i].startDate < endDate && startDate < listRentals[i].endDate) {
                return false;
            }
        }
        return true;
    }

    function rent(uint256 tokenId, uint256 startDate, uint256 endDate) public payable {
        require(isNftListed[tokenId], "NFT is not list on marketplace");
        require(
            isAvailableForRent(tokenId, startDate, endDate),
            "Perioada de rezervare pentru acest nft nu este disponibila"
        );
        require(msg.sender != ownerNft[tokenId], "Owner can't rent their own NFT");
        require(startDate >= block.timestamp, "Rezervarea nu e facuta in avans");
        require(endDate > startDate, "Data finala mai mare ca data de inceput");

        uint256 numberOfDays = (endDate - startDate) / 1 days;
        uint256 totalPrice = pricePerDay[tokenId] * (numberOfDays);
        require(numberOfDays >= 1, "Minim o zi");
        require(msg.value == totalPrice, "Not enough money");

        rentalTokenId[tokenId].push(
            Rental({renterNft: msg.sender, startDate: startDate, endDate: endDate, price: totalPrice, hoursForCheckIn: hoursToCheckIn[tokenId], checkedIn: false})
        );

        emit NFTRented(tokenId, msg.sender, numberOfDays, totalPrice, startDate, endDate);
    }

    function checkIn(uint256 tokenId) public {
        Rental[] storage rentalForTokenId = rentalTokenId[tokenId];
        bool existRental = false;
        require(properties.userOf(tokenId) == address(0), "NFT is already rented");

        for (uint256 i = 0; i < rentalForTokenId.length; i++) {
            if (rentalForTokenId[i].renterNft == msg.sender && rentalForTokenId[i].checkedIn == false) {
                //if(block.timestamp >= rentalForTokenId[i].startDate && block.timestamp <= rentalForTokenId[i].startDate + hoursToCheckIn[tokenId] * 1 hours) {
                    uint256 checkInStart = rentalForTokenId[i].startDate;
                    uint256 checkInEnd = checkInStart + (hoursToCheckIn[tokenId] * 1 hours);

                    require(block.timestamp >= checkInStart, "Too early for check-in");
                    require(block.timestamp <= checkInEnd, "Check-in expired");
                    
                    uint64 expires = uint64(rentalForTokenId[i].endDate);
                    properties.setUser(tokenId, msg.sender, expires);
                    rentalForTokenId[i].checkedIn = true;

                    emit NFTCheckIn(tokenId, msg.sender, rentalForTokenId[i].startDate, rentalForTokenId[i].endDate);
                    existRental = true;
                    break;
                //}
            }
        }
        require(existRental, "Rezervarea nu este diponibila pentru checkin");
    }

    function checkout(uint256 tokenId) public {
        require(properties.userOf(tokenId) == address(0), "NFT is already rented");

        Rental [] storage rentalForTokenId = rentalTokenId[tokenId];

        for (uint256 i = 0; i < rentalForTokenId.length; i++) {
            if (rentalForTokenId[i].checkedIn == true) {
                if(block.timestamp >= rentalForTokenId[i].endDate) {
                    rentalForTokenId[i].checkedIn = false;

                    emit NFTCheckOut(tokenId, msg.sender, rentalForTokenId[i].startDate, rentalForTokenId[i].endDate);
                    uint256 numberOfDays = (rentalForTokenId[i].endDate - rentalForTokenId[i].startDate) / 1 days;
                    uint256 totalPrice = pricePerDay[tokenId] * (numberOfDays);

                    uint256 valueForOwner = (90 * totalPrice) / 100;
                    uint256 valueForMarketplace = totalPrice - valueForOwner;

                    payable(ownerNft[tokenId]).transfer(valueForOwner);
                    payable(ownerMarketplaceAddress).transfer(valueForMarketplace);

                    rentalForTokenId[i] = rentalForTokenId[rentalForTokenId.length - 1];
                    rentalForTokenId.pop();
                    break;
                }
            }
        }
    }

    function cancel(uint256 tokenId) public {
        Rental [] storage rentalForTokenId = rentalTokenId[tokenId];

        for (uint256 i = 0; i < rentalForTokenId.length; i++) {
            if (rentalForTokenId[i].renterNft == msg.sender && block.timestamp < rentalForTokenId[i].startDate) {
                    uint256 numberOfDays = (rentalForTokenId[i].endDate - rentalForTokenId[i].startDate) / 1 days;
                    uint256 totalPrice = pricePerDay[tokenId] * (numberOfDays);
                    
                    uint256 valueForRenter = (90 * totalPrice) / 100;
                    uint256 valueForOwner = totalPrice - valueForRenter;

                    payable(ownerNft[tokenId]).transfer(valueForOwner);
                    payable(msg.sender).transfer(valueForRenter);

                    emit NFTCancel(tokenId, msg.sender, rentalForTokenId[i].startDate, rentalForTokenId[i].endDate);
                    rentalForTokenId[i] = rentalForTokenId[rentalForTokenId.length - 1];
                    rentalForTokenId.pop();
                    break;
            }
        }
    }
}
