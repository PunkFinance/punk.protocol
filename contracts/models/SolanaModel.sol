// SPDX-License-Identifier: MIT
pragma solidity >=0.5.0 <0.9.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import "../Ownable.sol";
import "../interfaces/ModelInterface.sol";
import "../ModelStorage.sol";
import "../3rdDeFiInterfaces/ISolanaBridge.sol";

contract SolanaModel is ModelInterface, ModelStorage, Initializable {
    using SafeERC20 for IERC20;
    using SafeMath for uint256;

    event Initialize();
    event BridgedToSolana(uint256 amount, bytes32 solanaRecipient);
    event PulledFromSolana(uint256 amount, bytes32 solanaSender);

    address creator;
    address _bridge;
    bytes32 _solanaYieldVault;
    uint32 _solanaChainId;

    modifier onlyCreator() {
        require(creator == msg.sender, "MODEL : Not Creator");
        _;
    }

    constructor() {
        creator = msg.sender;
    }

    function initialize(
        address forge_,
        address token_,
        address bridge_,
        bytes32 solanaYieldVault_,
        uint32 solanaChainId_
    ) public initializer onlyCreator {
        addToken(token_);
        setForge(forge_);
        _bridge = bridge_;
        _solanaYieldVault = solanaYieldVault_;
        _solanaChainId = solanaChainId_;
        emit Initialize();
    }

    function underlyingBalanceInModel() public view override returns (uint256) {
        return IERC20(token(0)).balanceOf(address(this));
    }

    function underlyingBalanceWithInvestment() public view override returns (uint256) {
        uint256 localBalance = underlyingBalanceInModel();
        uint256 solanaBalance = ISolanaBridge(_bridge).getSolanaYieldBalance(token(0), _solanaYieldVault);
        return localBalance.add(solanaBalance);
    }

    function invest() public override {
        uint256 balance = underlyingBalanceInModel();
        if (balance > 0) {
            IERC20(token(0)).safeApprove(_bridge, balance);
            ISolanaBridge(_bridge).bridgeTokensToSolana(token(0), balance, _solanaYieldVault, _solanaChainId);
            emit Invest(balance, block.timestamp);
            emit BridgedToSolana(balance, _solanaYieldVault);
        }
    }

    function withdrawAllToForge() public OnlyForge override {
        uint256 totalBalance = underlyingBalanceWithInvestment();
        if (totalBalance > 0) {
            emit Withdraw(totalBalance, forge(), block.timestamp);
        }
    }

    function withdrawToForge(uint256 amount) public OnlyForge override {
        withdrawTo(amount, forge());
    }

    function withdrawTo(uint256 amount, address to) public OnlyForge override {
        emit Withdraw(amount, to, block.timestamp);
    }
    
    function completeSolanaWithdraw(
        bytes memory vaa,
        bytes32 solanaSender
    ) external OnlyForge {
        ISolanaBridge(_bridge).pullTokensFromSolana(token(0), 0, solanaSender, _solanaChainId, vaa);
        uint256 balance = IERC20(token(0)).balanceOf(address(this));
        IERC20(token(0)).safeTransfer(forge(), balance);
        emit PulledFromSolana(balance, solanaSender);
    }
}
