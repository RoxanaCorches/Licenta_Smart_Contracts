// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "src/interface/IERC4907.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "src/KYCNFT.sol";

contract PropertyNFT is ERC721URIStorage, IERC4907, Ownable {

    KYCNFT public kycNft;

    uint256 public tokenIdCounter;

    mapping(uint256 => info) public userInfo;

    mapping(uint256 => string) public tokenUri;

    struct info {
        address user;
        uint256 expires;
    }

    constructor(address kyc) ERC721("PropertyNFT", "property") Ownable(msg.sender) {
        kycNft = KYCNFT(kyc);
    }

   event Minted(address indexed to, uint256 indexed tokenId);

    function mint(address to, string memory _tokenUri) public returns (uint256){
        require(msg.sender == to, "You can mint only for yourself");
        require(kycNft.balanceOf(to) == 1, "NFT doesn't mint");
        tokenIdCounter++;
        _safeMint(to, tokenIdCounter);
        _setTokenURI(tokenIdCounter, _tokenUri);
        emit Minted(to, tokenIdCounter);
        return tokenIdCounter;
    }

    function setUser(uint256 tokenId, address user, uint64 expires) public override {
        require(
            _isAuthorized(ownerOf(tokenId), msg.sender, tokenId),
            "You are not allowed to call this function because you are not the owner or an approved address for this NFT"
        );
        userInfo[tokenId] = info(user, expires);
        emit UpdateUser(tokenId, user, expires);
    }

    function userOf(uint256 tokenId) external view override returns (address) {
        if (userInfo[tokenId].expires > block.timestamp) {
            return userInfo[tokenId].user;
        } else {
            return address(0);
        }
    }

    function userExpires(uint256 tokenId) external view override returns (uint256) {
        return userInfo[tokenId].expires;
    }
}
