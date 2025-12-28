// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script} from "forge-std/Script.sol";
import {KYCNFTContract} from "../src/KYCNFTContract.sol";

contract KYCNFTContractScript is Script {
    KYCNFTContract public kyc;

    function setUp() public {}

    function run() public {
        vm.startBroadcast();

        kyc = new KYCNFTContract();

        vm.stopBroadcast();
    }
}
