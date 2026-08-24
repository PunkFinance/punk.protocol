// SPDX-License-Identifier: MIT
pragma solidity >=0.5.0 <0.9.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import "../Ownable.sol";
import "../interfaces/ModelInterface.sol";
import "../ModelStorage.sol";

interface ILendingPool {
    function deposit(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);
}

contract AaveModel is ModelInterface, ModelStorage, Initializable {
    using SafeERC20 for IERC20;
    using SafeMath for uint;

    event Initialize();

    address creator;

    address _aToken;
    address _lendingPool;

    modifier onlyCreator() {
        require( creator == msg.sender, "MODEL : Not Creator" );
        _;
    }

    constructor(){
        creator = msg.sender;
    }

    function initialize( 
        address forge_, 
        address token_,
        address aToken_,
        address lendingPool_
    ) public initializer onlyCreator {
        addToken( token_ );
        setForge( forge_ );
        _aToken = aToken_;
        _lendingPool = lendingPool_;

        emit Initialize();
    }

    function underlyingBalanceInModel() public override view returns ( uint256 ){
        return IERC20( token( 0 ) ).balanceOf( address( this ) );
    }

    function underlyingBalanceWithInvestment() public override view returns ( uint256 ){
        return underlyingBalanceInModel().add( IERC20( _aToken ).balanceOf( address( this ) ) );
    }

    function invest() public override {
        uint256 balance = underlyingBalanceInModel();
        if (balance > 0) {
            IERC20( token( 0 ) ).safeApprove( _lendingPool, balance );
            ILendingPool( _lendingPool ).deposit( token( 0 ), balance, address( this ), 0 );
            emit Invest( balance, block.timestamp );
        }
    }

    function withdrawAllToForge() public OnlyForge override {
        uint256 aTokenBalance = IERC20( _aToken ).balanceOf( address( this ) );
        if (aTokenBalance > 0) {
            ILendingPool( _lendingPool ).withdraw( token( 0 ), aTokenBalance, address( this ) );
        }
        
        uint256 totalBalance = underlyingBalanceInModel();
        if (totalBalance > 0) {
            IERC20( token( 0 ) ).safeTransfer( forge(), totalBalance );
        }
        
        emit Withdraw( totalBalance, forge(), block.timestamp );
    }

    function withdrawToForge( uint256 amount ) public OnlyForge override {
        withdrawTo( amount, forge() );
    }

    function withdrawTo( uint256 amount, address to ) public OnlyForge override {
        uint256 oldBalance = IERC20( token(0) ).balanceOf( address( this ) );
        
        if (oldBalance < amount) {
            uint256 toWithdraw = amount.sub( oldBalance );
            ILendingPool( _lendingPool ).withdraw( token( 0 ), toWithdraw, address( this ) );
        }
        
        uint256 newBalance = IERC20( token(0) ).balanceOf( address( this ) );
        uint256 amountToSend = newBalance.sub( oldBalance );
        
        if (amountToSend > amount) {
            amountToSend = amount;
        }
        
        require(amountToSend > 0, "MODEL : WITHDRAW BALANCE IS ZERO");
        IERC20( token( 0 ) ).safeTransfer( to, amountToSend );
        
        emit Withdraw( amount, to, block.timestamp);
    }
}