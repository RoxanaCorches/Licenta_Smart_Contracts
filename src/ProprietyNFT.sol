// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "src/interface/IERC4907.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "src/KYCNFT.sol";

contract ProprietyNFT is ERC721URIStorage, IERC4907 {
    struct info{
        address user;
        uint256 expires;
    }
    uint256 private tokenIdCounter;
    mapping(uint256 => info) public userInfo;

    address public ownerr;

    KYCNFT public kycNFT;

    constructor(address kyc) ERC721("ProprietyNFT", "propriety"){
        kycNFT = KYCNFT(kyc);
    }

    function mint(string memory tokenUri) public {
        require(kycNFT.balanceOf(msg.sender) == 1, "NFT doesn't mint");
        tokenIdCounter++;
        _safeMint(msg.sender, tokenIdCounter);
        _setTokenURI(tokenIdCounter, tokenUri);
    }

    function setUser(uint256 tokenId, address user, uint64 expires) public override {
        require(_isAuthorized(ownerOf(tokenId), msg.sender, tokenId), "You are not allowed to call this function because you are not the owner or an approved address for this NFT");
        userInfo[tokenId] = info(user, expires);
        emit UpdateUser(tokenId, user, expires);
    }

    function userOf(uint256 tokenId) external view override returns (address) {
        if(userInfo[tokenId].expires > block.timestamp){
            return userInfo[tokenId].user;
        }
        else{
            return address(0);
        }
    }

    function userExpires(uint256 tokenId) external view override returns(uint256){
        return userInfo[tokenId].expires;
    }
}
