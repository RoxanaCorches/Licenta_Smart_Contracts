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
        bool checkedIn;
    }

    mapping(uint256 => bool) public isNftListed;

    mapping(uint256 => address) public ownerNft;

    mapping(uint256 => uint256) public pricePerDay;

    mapping(uint256 => uint256) public hoursToCheckIn;

    mapping(uint256 => uint256) public hoursIn;
    mapping(uint256 => uint256) public hoursOut;

    mapping(uint256 => uint256) public checkInStart;
    mapping(uint256 => uint256) public checkInEnd;

    mapping(uint256 => Rental[]) public rentalTokenId;

    uint256 public rentalIdNext;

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

    function listNftOnMarketplace(uint256 tokenId, uint256 price, uint256 startHours, uint256 endHours) public {
        require(!isNftListed[tokenId], "NFT with this tokenId is already listed on marketplace");

        isNftListed[tokenId] = true;
        ownerNft[tokenId] = msg.sender;
        pricePerDay[tokenId] = price;
        hoursIn[tokenId] = startHours;
        hoursOut[tokenId] = endHours;
        properties.transferFrom(msg.sender, address(this), tokenId);

        emit NFTListed(msg.sender, address(this), tokenId, price);
    }

    function delistNftFromMarketplace(uint256 tokenId) public {
        require(isNftListed[tokenId] == true, "NFT with this tokenId is not listed on marketplace");
        require(ownerNft[tokenId] == msg.sender, "Must be owner to delist a NFT");

        isNftListed[tokenId] = false;
        ownerNft[tokenId] = address(0);
        pricePerDay[tokenId] = 0;
        hoursIn[tokenId] = 0;
        hoursOut[tokenId] = 0;

        properties.transferFrom(address(this), msg.sender, tokenId);
        emit NFTDelisted(msg.sender, tokenId);
    }

    function updatePricePerDay(uint256 tokenId, uint256 newPrice) public {
        require(ownerNft[tokenId] == msg.sender, "Update price per day.");

        pricePerDay[tokenId] = newPrice;

        emit updatePrice(tokenId, newPrice);
    }

    function updateHoursToCheckIn(uint256 tokenId, uint256 startHours,uint256 endHours ) public {
        require(ownerNft[tokenId] == msg.sender, "Update hours to check-in.");

        hoursIn[tokenId] = startHours;
        hoursOut[tokenId] = endHours;
    }

    function updatePriceAndHours(uint256 tokenId, uint256 newPrice, uint256 startHours, uint256 endHours) public {
        require(ownerNft[tokenId] == msg.sender, "Update price per day and hours for check-in.");

        pricePerDay[tokenId] = newPrice;
        hoursIn[tokenId] = startHours;
        hoursOut[tokenId] = endHours;
    }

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
            "The booking period is not available!"
        );
        require(msg.sender != ownerNft[tokenId], "Owner can't rent their own NFT");
        uint256 rentalId = rentalIdNext;
        rentalIdNext++;

        checkInStart[rentalId] = startDate + hoursIn[tokenId] * 1 hours;
        checkInEnd[rentalId] = startDate + hoursOut[tokenId] * 1 hours;

        require(startDate >= block.timestamp, "The reservation is not made in advance.");
        require(endDate > startDate, "The end date must be after the start date.");

        uint256 numberOfDays = (endDate - startDate) / 1 days;
        uint256 totalPrice = pricePerDay[tokenId] * (numberOfDays);
        require(numberOfDays >= 1, "At least one day!");
        require(msg.value == totalPrice, "Not enough money.");

        rentalTokenId[tokenId].push(
            Rental({renterNft: msg.sender, startDate: startDate, endDate: endDate, price: totalPrice, checkedIn: false})
        );

        emit NFTRented(tokenId, msg.sender, numberOfDays, totalPrice, startDate, endDate);
    }

    function checkIn(uint256 tokenId) public {
        Rental[] storage rentalForTokenId = rentalTokenId[tokenId];
        bool existRental = false;
        require(properties.userOf(tokenId) == address(0), "NFT is already rented.");

        for (uint256 i = 0; i < rentalForTokenId.length; i++) {
            if (rentalForTokenId[i].renterNft == msg.sender && rentalForTokenId[i].checkedIn == false) {
                //if(block.timestamp >= rentalForTokenId[i].startDate && block.timestamp <= rentalForTokenId[i].startDate + hoursToCheckIn[tokenId] * 1 hours) {
                    //uint256 startCheckIn = rentalForTokenId[i].startDate + hoursIn[tokenId] * 1 hours ;
                    //uint256 endCheckIn = rentalForTokenId[i].startDate + hoursOut[tokenId] * 1 hours;

                    require(block.timestamp >= checkInStart[i], "Too early for check-in!");
                    require(block.timestamp <= checkInEnd[i], "Check-in expired!");
                    
                    uint64 expires = uint64(rentalForTokenId[i].endDate);
                    properties.setUser(tokenId, msg.sender, expires);
                    rentalForTokenId[i].checkedIn = true;

                    emit NFTCheckIn(tokenId, msg.sender, rentalForTokenId[i].startDate, rentalForTokenId[i].endDate);
                    existRental = true;
                    break;
                //}
            }
        }
        require(existRental, "The booking is not available for check-in.");
    }

    function checkout(uint256 tokenId) public {
        require(properties.userOf(tokenId) == address(0), "NFT is already rented.");

        Rental [] storage rentalForTokenId = rentalTokenId[tokenId];

        for (uint256 i = 0; i < rentalForTokenId.length; i++) {
            if (rentalForTokenId[i].checkedIn == true) {
                if(block.timestamp  / 1 days >= rentalForTokenId[i].endDate / 1 days) {
                    rentalForTokenId[i].checkedIn = false;

                    emit NFTCheckOut(tokenId, msg.sender, rentalForTokenId[i].startDate, rentalForTokenId[i].endDate);
                    uint256 totalPrice = rentalForTokenId[i].price;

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
