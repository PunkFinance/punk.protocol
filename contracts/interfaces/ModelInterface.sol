// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface ModelInterface {
    function getModelName() external view returns (string memory);
    function deposit(address user, uint256 amount) external;
    function withdraw(address user, uint256 amount) external;
}