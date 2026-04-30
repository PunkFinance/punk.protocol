import { expect } from "chai";
import { Tokens, AaveAddresses, UniswapAddresses } from "../../shared/mockInfo"

export function initialBehavior(): void {
    context("Initailize", function() {

        it('should Success initialize', async function() {
            const aaveModel = this.contracts.aaveModel
            await expect(aaveModel.initialize(
                this.contracts.forge.address,
                Tokens.Dai,
                AaveAddresses.aDai,
                AaveAddresses.LendingPool,
                AaveAddresses.IncentivesController,
                AaveAddresses.stkAAVE,
                UniswapAddresses.UniswapV2Router02
            )).emit( aaveModel, "Initialize" )
        })

        it('should revert Already initialized', async function() {
            const aaveModel = this.contracts.aaveModel
            await expect(aaveModel.initialize(
                this.contracts.forge.address,
                Tokens.Dai,
                AaveAddresses.aDai,
                AaveAddresses.LendingPool,
                AaveAddresses.IncentivesController,
                AaveAddresses.stkAAVE,
                UniswapAddresses.UniswapV2Router02
            )).to.be.reverted
        })

    })
}
