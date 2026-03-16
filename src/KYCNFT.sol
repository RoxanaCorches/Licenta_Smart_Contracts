// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract KYCNFT is ERC721, Ownable {
    uint256 private tokenId;

    mapping(address => bool) public hasMinted;

    event Minted(address indexed to, uint256 indexed tokenId);

    constructor() ERC721("KYCNFT", "KYC") Ownable(msg.sender) {}

    function mint(address to) external onlyOwner() {
        require(!hasMinted[to], "Already minted");
        tokenId++;
        _safeMint(to, tokenId);
        hasMinted[to] = true;
        emit Minted(to, tokenId);
    }

    function _update(address to, uint256 _tokenId, address auth) internal override returns (address) {
        address from = _ownerOf(_tokenId);
        if (from != address(0) && to != address(0)) {
            revert("Soulbound NFT: transfer not allowed");
        }
        return super._update(to, _tokenId, auth);
    }
}
