# Curve Convex Yield Strategy

## Overview
This strategy maximizes yield for stablecoin deposits (DAI/USDC/USDT) by utilizing the Curve 3pool and staking the resulting LP tokens in Convex Finance. This provides continuous compounding through CRV and CVX rewards, achieving optimal high-yield with low smart contract risk.

## Mechanism
1. **Deposit**: User deposits stablecoins which are routed into Curve 3pool to mint 3CRV LP tokens.
2. **Stake**: The 3CRV LP tokens are automatically staked into the Convex Finance Booster contract.
3. **Harvest**: Periodically, CRV and CVX rewards are claimed. These are swapped back into the underlying stablecoin and re-deposited, creating a continuous compounding effect.
4. **Withdraw**: LP tokens are unstaked from Convex, removed from Curve liquidity, and the original stablecoin is returned to the user.

## Infographics
```
[User] --> (Stablecoins) --> [Punk Saver Forge]
[Punk Saver Forge] --> (Deposit) --> [Curve 3pool]
[Curve 3pool] --> (3CRV LP) --> [Convex Booster]
[Convex Booster] --> (Staked LP) --> [Convex Rewards]
[Convex Rewards] --> (CRV + CVX) --> [Harvest & Swap] --> (Stablecoins) --> [Reinvest]
```

## Simulated Rate of Return
Based on historical 3pool + Convex APY (average 8-12% over the last 12 months):
- **Principal**: $10,000 USDC
- **Duration**: 1 Year
- **Average APY**: 10%
- **Expected Yield**: $1,000 USDC
- **Continuous Compounding Effect**: With weekly harvests, the effective APY increases to ~10.5% due to reinvestment of CRV/CVX emissions.
