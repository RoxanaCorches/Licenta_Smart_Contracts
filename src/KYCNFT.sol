// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract KYCNFT is ERC721, Ownable {
    uint256 private tokenId;

    mapping(address => bool) public hasMinted;

    constructor() ERC721("KYCNFT", "KYC") Ownable(msg.sender) {}

    function mint() external {
        require(!hasMinted[msg.sender], "Already minted");
        tokenId++;
        _safeMint(msg.sender, tokenId);
        hasMinted[msg.sender] = true;
    }

    function _update(address to, uint256 tokenId,address auth) internal override returns (address) {
        address from = _ownerOf(tokenId);

        if (from != address(0) && to != address(0)) {
            revert("Soulbound NFT: transfer not allowed");
        }
        return super._update(to, tokenId, auth);
    }
}
