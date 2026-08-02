# BTC Yield Strategy for Punk Protocol

## Overview

This BTC Yield Strategy implements a diversified approach to maximize returns on BTC-based ERC20 tokens (WBTC, renBTC) while maintaining stability and security.

## Strategy Components

### 1. Dual Protocol Allocation

The strategy splits investments between two proven DeFi protocols:

- **Compound Finance (40%)**: Provides stable, low-risk yields through lending markets
- **Curve + Convex (60%)**: Offers higher yields through liquidity provision and reward farming

### 2. Key Features

#### Safety
- Uses battle-tested protocols (Compound, Curve, Convex)
- Implements ReentrancyGuard for security
- SafeERC20 for all token transfers
- Diversification reduces single-protocol risk

#### Profitability
- Compound: ~2-4% APY on WBTC
- Curve + Convex: ~3-8% APY on renBTC pool with CRV/CVX rewards
- Combined weighted APR: ~2.5-6%

#### Flexibility
- Rebalancing function to adjust allocations based on market conditions
- Supports multiple BTC tokens (WBTC, renBTC)
- Modular design for easy upgrades

## Smart Contract Architecture

### Main Contract: BTCYieldModel.sol

Implements the ModelInterface and inherits from ModelStorage:

```solidity
function supply(uint256 _amount) external override onlyForge
function redeem(address _account, uint256 _amount) external override onlyForge
function getBalance(address _account) public view override
function getAPR() external view override
```

### Kovan Testnet Version: BTCYieldModelKovan.sol

Simplified version for testing with mock contracts:
- MockCompound.sol: Simulates Compound cToken behavior
- MockCurve.sol: Simulates Curve pool behavior

## Deployment Instructions

### Mainnet Deployment

1. Deploy BTCYieldModel with parameters:
   - `_forge`: Address of Punk Protocol Forge contract
   - `_token`: WBTC address (0x2260FAC5E5542a773Aa44fBCfeDf7C193bc2C599)
   - `_compoundAllocation`: 4000 (40%)

### Kovan Testnet Deployment

1. Deploy MockWBTC (ERC20 token)
2. Deploy MockCompound with MockWBTC address
3. Deploy MockCurve with MockWBTC address
4. Deploy BTCYieldModelKovan with:
   - Forge address
   - MockWBTC address
   - MockCompound address
   - MockCurve address
   - Allocation: 4000 (40%)

## Testing

### Test Scenarios

1. **Supply Test**: Deposit WBTC and verify allocation
2. **Redeem Test**: Withdraw funds and verify correct amounts
3. **Balance Test**: Check accurate balance reporting
4. **APR Test**: Verify APR calculation
5. **Rebalance Test**: Test allocation adjustments

### Development Tools

Required tools:
- Hardhat or Truffle for development
- OpenZeppelin contracts
- Web3.js or Ethers.js for interaction

```bash
npm install --save-dev hardhat
npm install @openzeppelin/contracts
npm install ethers
```

## Integration with Punk Protocol

The strategy integrates seamlessly with Punk Protocol's Saver Forge:

1. User deposits BTC tokens through Saver
2. Forge calls `supply()` on BTCYieldModel
3. Strategy allocates funds to Compound and Curve/Convex
4. Yields accumulate automatically
5. User withdrawals trigger `redeem()` function
6. Periodic cash flows generated as per user settings

## Risk Management

### Protocol Risks
- **Compound**: Smart contract risk, liquidation risk (minimal for supply-only)
- **Curve**: Impermanent loss (minimal for BTC/renBTC pool), smart contract risk
- **Convex**: Additional smart contract layer risk

### Mitigation Strategies
- Diversification across multiple protocols
- Use of audited, established protocols
- Conservative allocation (40/60 split)
- Rebalancing capability for risk adjustment

## Performance Metrics

### Expected Returns
- Conservative estimate: 2.5% APY
- Moderate estimate: 4% APY
- Optimistic estimate: 6% APY

### Gas Efficiency
- Batch operations where possible
- Optimized approval patterns
- Minimal state changes

## Future Enhancements

1. **Dynamic Rebalancing**: Automated allocation adjustments based on APY
2. **Additional Protocols**: Integration with Aave, Yearn, BadgerDAO
3. **Reward Harvesting**: Automated CRV/CVX claiming and compounding
4. **Flash Loan Protection**: Additional security measures
5. **Gas Optimization**: Further reduce transaction costs

## License

MIT License

## Support

For questions or issues:
- GitHub Issues: [PunkFinance/punk.protocol](https://github.com/PunkFinance/punk.protocol)
- Discord: [Punk Protocol Discord](https://discord.com/invite/punk)
- Channel: 👾︲hackathon

## Conclusion

This BTC Yield Strategy provides a balanced approach to generating returns on BTC-based assets while prioritizing security and stability. The dual-protocol allocation ensures diversification, and the modular design allows for future enhancements as the DeFi ecosystem evolves.