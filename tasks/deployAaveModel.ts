import { task } from "hardhat/config";

task("deploy-aave-model", "Deploys the AaveModel contract")
  .addParam("want", "The address of the stablecoin token")
  .addParam("atoken", "The address of the AToken")
  .addParam("pool", "The address of the Aave Lending Pool")
  .addParam("forge", "The address of the Forge contract")
  .setAction(async (taskArgs, hre) => {
    const AaveModel = await hre.ethers.getContractFactory("AaveModel");
    const aaveModel = await AaveModel.deploy(
      taskArgs.want,
      taskArgs.atoken,
      taskArgs.pool,
      taskArgs.forge
    );

    await aaveModel.deployed();
    console.log("AaveModel deployed to:", aaveModel.address);
  });