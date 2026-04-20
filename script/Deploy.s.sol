// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "../src/KYCNFT.sol";
import "../src/PropertyNFT.sol";
import "../src/Marketplace.sol";

contract Deploy is Script {
    function run() external {
        vm.startBroadcast();
    

    KYCNFT kycNft = new KYCNFT();
    console.log("KYCNFT address:", address(kycNft));

    PropertyNFT propertyNft = new PropertyNFT(address(kycNft));
    console.log("PropertyNFT address:", address(propertyNft));

    Marketplace marketplace = new Marketplace(address(propertyNft), address(msg.sender)); 
    console.log("Marketplace address:", address(marketplace));

    vm.stopBroadcast();
    }
}
