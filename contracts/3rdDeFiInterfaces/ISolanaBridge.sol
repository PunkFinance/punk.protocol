// SPDX-License-Identifier: MIT
pragma solidity >=0.5.0 <0.9.0;

interface ISolanaBridge {
    function bridgeTokensToSolana(address token, uint256 amount, bytes32 solanaRecipient, uint32 destChainId) external returns (uint64 sequence);
    function pullTokensFromSolana(address token, uint256 amount, bytes32 solanaSender, uint32 srcChainId, bytes memory vaa) external;
    function getSolanaYieldBalance(address token, bytes32 solanaAccount) external view returns (uint256);
}
