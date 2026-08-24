// SPDX-License-Identifier: MIT
pragma solidity >=0.5.0 <0.9.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import "../Ownable.sol";
import "../interfaces/ModelInterface.sol";
import "../ModelStorage.sol";
import "../3rdDeFiInterfaces/IUniswapV2Router.sol";

interface ILendingPool {
    function deposit(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);
}

interface IAToken {
    function balanceOf(address account) external view returns (uint256);
}

contract AaveWBTCModel is ModelInterface, ModelStorage, Initializable {
    using SafeERC20 for IERC20;
    using SafeMath for uint256;

    event Swap(uint256 rewardAmount, uint256 underlying);
    event Initialize();

    address public creator;
    address public lendingPool;
    address public aWBTC;
    address public rewardToken;
    address public uRouterV2;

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
        address lendingPool_,
        address aWBTC_,
        address rewardToken_,
        address uRouterV2_
    ) public initializer onlyCreator {
        addToken(token_);
        setForge(forge_);
        lendingPool = lendingPool_;
        aWBTC = aWBTC_;
        rewardToken = rewardToken_;
        uRouterV2 = uRouterV2_;
        emit Initialize();
    }

    function underlyingBalanceInModel() public override view returns (uint256) {
        return IERC20(token(0)).balanceOf(address(this));
    }

    function underlyingBalanceWithInvestment() public override view returns (uint256) {
        return underlyingBalanceInModel().add(IAToken(aWBTC).balanceOf(address(this)));
    }

    function invest() public override {
        uint256 bal = underlyingBalanceInModel();
        if (bal > 0) {
            IERC20(token(0)).safeApprove(lendingPool, 0);
            IERC20(token(0)).safeApprove(lendingPool, bal);
            ILendingPool(lendingPool).deposit(token(0), bal, address(this), 0);
            emit Invest(bal, block.timestamp);
        }
    }

    function reinvest() public {
        _swapRewardToUnderlying();
        invest();
    }

    function withdrawAllToForge() public OnlyForge override {
        uint256 investedBal = IAToken(aWBTC).balanceOf(address(this));
        if (investedBal > 0) {
            ILendingPool(lendingPool).withdraw(token(0), uint256(-1), address(this));
        }
        uint256 totalBal = underlyingBalanceInModel();
        if (totalBal > 0) {
            IERC20(token(0)).safeTransfer(forge(), totalBal);
            emit Withdraw(totalBal, forge(), block.timestamp);
        }
    }

    function withdrawToForge(uint256 amount) public OnlyForge override {
        withdrawTo(amount, forge());
    }

    function withdrawTo(uint256 amount, address to) public OnlyForge override {
        uint256 oldBalance = IERC20(token(0)).balanceOf(address(this));
        
        if (oldBalance < amount) {
            uint256 needed = amount.sub(oldBalance);
            ILendingPool(lendingPool).withdraw(token(0), needed, address(this));
        }
        
        uint256 newBalance = IERC20(token(0)).balanceOf(address(this));
        uint256 withdrawnAmount = newBalance.sub(oldBalance);
        
        uint256 transferAmount = withdrawnAmount > amount ? amount : withdrawnAmount;
        if (oldBalance >= amount) {
            transferAmount = amount;
        }

        require(transferAmount > 0, "MODEL : REDEEM BALANCE IS ZERO");
        
        IERC20(token(0)).safeTransfer(to, transferAmount);
        emit Withdraw(transferAmount, to, block.timestamp);
    }

    function _swapRewardToUnderlying() internal {
        uint256 balance = IERC20(rewardToken).balanceOf(address(this));
        if (balance > 0 && rewardToken != token(0)) {
            IERC20(rewardToken).safeApprove(uRouterV2, 0);
            IERC20(rewardToken).safeApprove(uRouterV2, balance);
            address[] memory path = new address[](3);
            path[0] = rewardToken;
            path[1] = IUniswapV2Router(uRouterV2).WETH();
            path[2] = token(0);
            
            IUniswapV2Router(uRouterV2).swapExactTokensForTokens(
                balance,
                1,
                path,
                address(this),
                block.timestamp + (15 * 60)
            );
            emit Swap(balance, underlyingBalanceInModel());
        }
    }
}