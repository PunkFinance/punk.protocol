import { expect } from "chai";

export function setUpBehavior(): void {
    context("SetUp", function() {

        it('should Revert withdrawTo', async function() {
            const aaveModel = this.contracts.aaveModel
            const forge = this.contracts.forge
            await expect( aaveModel.withdrawTo( forge.address, 100 ) ).to.be.reverted
        })

        it('should Revert withdrawToForge', async function() {
            const aaveModel = this.contracts.aaveModel
            await expect( aaveModel.withdrawToForge( 100 ) ).to.be.reverted
        })

        it('should Revert withdrawAllToForge', async function() {
            const aaveModel = this.contracts.aaveModel
            await expect( aaveModel.withdrawAllToForge() ).to.be.reverted
        })

    })

}
