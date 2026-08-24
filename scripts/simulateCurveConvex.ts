import { ethers } from "hardhat";

async function main() {
  const principal = 10000;
  const apy = 0.10;
  const compoundingPeriods = 52;

  const effectiveYield = principal * Math.pow(1 + apy / compoundingPeriods, compoundingPeriods) - principal;
  
  console.log(`Principal: $${principal}`);
  console.log(`Base APY: ${(apy * 100).toFixed(2)}%`);
  console.log(`Compounding Frequency: Weekly (${compoundingPeriods} times/year)`);
  console.log(`Expected Yield after 1 year: $${effectiveYield.toFixed(2)}`);
  console.log(`Effective APY: ${((effectiveYield / principal) * 100).toFixed(2)}%`);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
