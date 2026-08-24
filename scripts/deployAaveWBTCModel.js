const { ethers } = require("hardhat");

async function main() {
  const FORGE = "0x0000000000000000000000000000000000000000"; 
  const WBTC_KOVAN = "0xd3A691C857C8B0c13E406649714B00850C090481"; 
  const AAVE_LENDING_POOL_KOVAN = "0xE0fBa4FcEF22C10352616426e38370D6A380A93b"; 
  const AWBTC_KOVAN = "0xB84313473e930330d93A11B9A39b814893a1340d"; 
  const WETH_KOVAN = "0xd0A1E359811322d97991E03f863a0C30C2cF029C";
  const ROUTER_KOVAN = "0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D"; 

  const AaveWBTCModel = await ethers.getContractFactory("AaveWBTCModel");
  const model = await AaveWBTCModel.deploy();
  await model.deployed();

  console.log("AaveWBTCModel deployed to:", model.address);

  await model.initialize(FORGE, WBTC_KOVAN, AAVE_LENDING_POOL_KOVAN, AWBTC_KOVAN, WETH_KOVAN, ROUTER_KOVAN);
  console.log("AaveWBTCModel initialized");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });