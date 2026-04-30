// SPDX-License-Identifier: MIT
pragma solidity >=0.5.0 <0.9.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import "../Ownable.sol";
import "../interfaces/ModelInterface.sol";
import "../ModelStorage.sol";
import "../3rdDeFiInterfaces/AaveInterfaces.sol";
import "../3rdDeFiInterfaces/IUniswapV2Router.sol";


contract AaveModel is ModelInterface, ModelStorage, Initializable{
    using SafeERC20 for IERC20;
    using SafeMath for uint;

    event Swap( uint rewardAmount, uint underlying );
    event Initialize();

    address creator;

    address _aToken;
    address _lendingPool;
    address _incentives;
    address _reward;
    address _uRouterV2;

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
        address lendingPool_,
        address incentives_,
        address reward_,
        address uRouterV2_ ) public initializer onlyCreator
        {
            addToken( token_ );
            setForge( forge_ );
            _aToken         = aToken_;
            _lendingPool    = lendingPool_;
            _incentives     = incentives_;
            _reward         = reward_;
            _uRouterV2      = uRouterV2_;

            emit Initialize();
    }

    function underlyingBalanceInModel() public override view returns ( uint256 ){
        return IERC20( token( 0 ) ).balanceOf( address( this ) );
    }

    function underlyingBalanceWithInvestment() public override view returns ( uint256 ){
        // aToken is 1:1 with underlying and rebases upward; balanceOf already reflects accrued interest.
        return underlyingBalanceInModel().add( IAToken( _aToken ).balanceOf( address( this ) ) );
    }

    function invest() public override {
        uint amount = underlyingBalanceInModel();
        IERC20( token( 0 ) ).safeApprove( _lendingPool, amount );
        emit Invest( amount, block.timestamp );
        ILendingPool( _lendingPool ).deposit( token( 0 ), amount, address( this ), 0 );
    }

    function reInvest() public {
        _claimRewards();
        _swapRewardToUnderlying();
        if( underlyingBalanceInModel() > 0 ){
            invest();
        }
    }

    function withdrawAllToForge() public OnlyForge override {
        _claimRewards();
        _swapRewardToUnderlying();

        uint aBalance = IAToken( _aToken ).balanceOf( address( this ) );
        if( aBalance > 0 ){
            ILendingPool( _lendingPool ).withdraw( token( 0 ), type(uint256).max, address( this ) );
        }

        uint balance = underlyingBalanceInModel();
        emit Withdraw( balance, forge(), block.timestamp );
        if( balance > 0 ){
            IERC20( token( 0 ) ).safeTransfer( forge(), balance );
        }
    }

    function withdrawToForge( uint256 amount ) public OnlyForge override {
        withdrawTo( amount, forge() );
    }

    function withdrawTo( uint256 amount, address to ) public OnlyForge override {
        uint oldBalance = IERC20( token( 0 ) ).balanceOf( address( this ) );
        ILendingPool( _lendingPool ).withdraw( token( 0 ), amount, address( this ) );
        uint newBalance = IERC20( token( 0 ) ).balanceOf( address( this ) );
        require( newBalance.sub( oldBalance ) > 0, "MODEL : REDEEM BALANCE IS ZERO" );
        IERC20( token( 0 ) ).safeTransfer( to, newBalance.sub( oldBalance ) );

        emit Withdraw( amount, forge(), block.timestamp );
    }

    function _claimRewards() internal {
        if( _incentives == address(0) ){ return; }
        address[] memory assets = new address[](1);
        assets[0] = _aToken;
        uint pending = IAaveIncentivesController( _incentives ).getRewardsBalance( assets, address( this ) );
        if( pending > 0 ){
            IAaveIncentivesController( _incentives ).claimRewards( assets, pending, address( this ) );
        }
    }

    function _swapRewardToUnderlying() internal {
        if( _reward == address(0) ){ return; }
        uint balance = IERC20( _reward ).balanceOf( address( this ) );
        if( balance > 0 ){

            IERC20( _reward ).safeApprove( _uRouterV2, balance );

            address[] memory path = new address[](3);
            path[0] = address( _reward );
            path[1] = IUniswapV2Router( _uRouterV2 ).WETH();
            path[2] = address( token( 0 ) );

            IUniswapV2Router( _uRouterV2 ).swapExactTokensForTokens(
                balance,
                1,
                path,
                address( this ),
                block.timestamp + ( 15 * 60 )
            );

            emit Swap( balance, underlyingBalanceInModel() );
        }
    }
}
