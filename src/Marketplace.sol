// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "src/interface/IERC4907.sol";
import "src/ProprietyNFT.sol";

contract Marketplace {
    ProprietyNFT public proprieties;
    mapping(uint256 => bool) public isNFTListed;
    mapping(uint256 => address) public ownerNFT;
    mapping(uint256 => bool) public isNFTRented; 
    mapping(uint256 => uint256) public pricePerDay;

    constructor(address nft){
        proprieties = ProprietyNFT(nft);
    }

    event NFTListed(
        address indexed owner,
        address indexed newOwner,
        uint256 tokenId,
        uint256 price
    );

    event NFTDelisted(
        address indexed owner,
        uint256 tokenId
    );

    event NFTRented(
        uint256 indexed tokenId, 
        address indexed renter, 
        uint64 indexed numberOfDays, 
        uint256 totalPrice,
        uint64 expires
    );

    function listNFTOnMarketplace(uint256 tokenId, uint256 price) public {
        require(!isNFTListed[tokenId],"NFT with this tokenId is already listed on marketplace");
        address newOwnerNFT = address(this);
        proprieties.transferFrom(msg.sender, newOwnerNFT, tokenId);
        isNFTListed[tokenId] = true;
        ownerNFT[tokenId] = msg.sender;
        pricePerDay[tokenId] = price;

        emit NFTListed(
            msg.sender,
             newOwnerNFT,
            tokenId,
            price
        );
    }

    function delistNFTFromMarketplace(uint256 tokenId, uint256 price) public{
        require(isNFTListed[tokenId] == true, "NFT with this tokenId is not listed on marketplace");
        require(ownerNFT[tokenId] == msg.sender, "Must be owner to delist a NFT");
        address newOwnerNFT = address(this);
        proprieties.transferFrom(newOwnerNFT, msg.sender, tokenId);
        isNFTListed[tokenId] = false;
        ownerNFT[tokenId] = address(0);
        pricePerDay[tokenId] = 0;

        emit NFTDelisted(
           msg.sender,
            tokenId
        );   
    }

   function rental(uint256 tokenId, uint64 numberOfDays) public payable  {
        require(isNFTListed[tokenId], "NFT is not list on marketplace");
        require(proprieties.userOf(tokenId) == address(0), "NFT is already rented");
        require(msg.sender != ownerNFT[tokenId], "Owner can't rent their own NFT");

        uint256 totalPrice = pricePerDay[tokenId] * (uint256(numberOfDays));
        require(msg.value == totalPrice, "Not enough money");

        uint64 expires = uint64(block.timestamp + numberOfDays * 2 minutes);
        proprieties.setUser(tokenId, msg.sender, expires);
        isNFTRented[tokenId] = true;

        payable(ownerNFT[tokenId]).transfer(totalPrice);

        emit NFTRented(
                tokenId,
                msg.sender,
                numberOfDays,
                totalPrice,
                expires
        );
   }
}
