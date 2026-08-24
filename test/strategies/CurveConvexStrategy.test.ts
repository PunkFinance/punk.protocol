import { expect } from "chai";
import { ethers } from "hardhat";
import { SignerWithAddress } from "@nomiclabs/hardhat-ethers/signers";

describe("CurveConvexStrategy", function () {
  let strategy: any;
  let owner: SignerWithAddress;
  let user: SignerWithAddress;
  let mockWant: any;
  let mockBooster: any;
  let mockRewards: any;

  beforeEach(async function () {
    [owner, user] = await ethers.getSigners();

    const MockERC20 = await ethers.getContractFactory("MockERC20");
    mockWant = await MockERC20.deploy("3CRV", "3CRV");

    const MockBooster = await ethers.getContractFactory("MockBooster");
    mockBooster = await MockBooster.deploy();

    const MockRewards = await ethers.getContractFactory("MockRewards");
    mockRewards = await MockRewards.deploy(mockWant.address);

    const Strategy = await ethers.getContractFactory("CurveConvexStrategy");
    strategy = await Strategy.deploy(
      mockWant.address,
      ethers.constants.AddressZero,
      mockBooster.address,
      mockRewards.address,
      1,
      owner.address,
      owner.address
    );

    await mockWant.mint(user.address, ethers.utils.parseEther("1000"));
    await mockWant.connect(user).approve(strategy.address, ethers.constants.MaxUint256);
  });

  it("should deposit and stake correctly", async function () {
    const amount = ethers.utils.parseEther("100");
    await strategy.connect(user).deposit(amount);
    expect(await strategy.balanceOf()).to.equal(amount);
  });

  it("should withdraw correctly", async function () {
    const amount = ethers.utils.parseEther("100");
    await strategy.connect(user).deposit(amount);
    
    await strategy.connect(user).withdraw(amount);
    expect(await mockWant.balanceOf(user.address)).to.equal(ethers.utils.parseEther("1000"));
  });
});
