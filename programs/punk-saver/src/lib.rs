use anchor_lang::prelude::*;
use anchor_spl::token::{self, Token, TokenAccount, Transfer};

declare_id!("PunkSaver1111111111111111111111111111111111");

#[program]
pub mod punk_saver {
    use super::*;

    pub fn initialize_saver(
        ctx: Context<InitializeSaver>,
        start_time: i64,
        interval: i64,
        occurrences: u64,
        amount_per_occurrence: u64,
    ) -> Result<()> {
        let saver = &mut ctx.accounts.saver_account;
        saver.owner = ctx.accounts.owner.key();
        saver.start_time = start_time;
        saver.interval = interval;
        saver.occurrences = occurrences;
        saver.amount_per_occurrence = amount_per_occurrence;
        saver.claimed_occurrences = 0;
        saver.total_deposited = 0;
        saver.is_active = true;
        saver.bump = ctx.bumps.saver_account;
        Ok(())
    }

    pub fn deposit(ctx: Context<Deposit>, amount: u64) -> Result<()> {
        let saver = &mut ctx.accounts.saver_account;
        require!(saver.is_active, SaverError::SaverInactive);
        
        let cpi_accounts = Transfer {
            from: ctx.accounts.user_token_account.to_account_info(),
            to: ctx.accounts.vault_token_account.to_account_info(),
            authority: ctx.accounts.owner.to_account_info(),
        };
        let cpi_program = ctx.accounts.token_program.to_account_info();
        let cpi_ctx = CpiContext::new(cpi_program, cpi_accounts);
        token::transfer(cpi_ctx, amount)?;

        saver.total_deposited += amount;
        Ok(())
    }

    pub fn claim_annuity(ctx: Context<ClaimAnnuity>) -> Result<()> {
        let saver = &mut ctx.accounts.saver_account;
        let clock = Clock::get()?;
        
        require!(saver.is_active, SaverError::SaverInactive);
        require!(clock.unix_timestamp >= saver.start_time, SaverError::StartTimeNotReached);
        require!(saver.claimed_occurrences < saver.occurrences, SaverError::AllClaimsMade);

        let elapsed = clock.unix_timestamp - saver.start_time;
        let expected_claims = (elapsed / saver.interval) as u64 + 1;
        let available_claims = expected_claims.min(saver.occurrences) - saver.claimed_occurrences;
        
        require!(available_claims > 0, SaverError::NoClaimsAvailable);

        let claim_amount = available_claims * saver.amount_per_occurrence;
        require!(claim_amount <= ctx.accounts.vault_token_account.amount, SaverError::InsufficientVaultFunds);

        let seeds = &[
            b"saver_vault",
            saver.owner.as_ref(),
            &[ctx.bumps.vault_authority],
        ];
        let signer = &[&seeds[..]];

        let cpi_accounts = Transfer {
            from: ctx.accounts.vault_token_account.to_account_info(),
            to: ctx.accounts.user_token_account.to_account_info(),
            authority: ctx.accounts.vault_authority.to_account_info(),
        };
        let cpi_program = ctx.accounts.token_program.to_account_info();
        let cpi_ctx = CpiContext::new_with_signer(cpi_program, cpi_accounts, signer);
        token::transfer(cpi_ctx, claim_amount)?;

        saver.claimed_occurrences += available_claims;
        if saver.claimed_occurrences == saver.occurrences {
            saver.is_active = false;
        }

        Ok(())
    }
}

#[derive(Accounts)]
pub struct InitializeSaver<'info> {
    #[account(mut)]
    pub owner: Signer<'info>,
    #[account(
        init,
        payer = owner,
        space = 90,
        seeds = [b"saver", owner.key().as_ref()],
        bump
    )]
    pub saver_account: Account<'info, SaverAccount>,
    pub system_program: Program<'info, System>,
}

#[derive(Accounts)]
pub struct Deposit<'info> {
    #[account(mut)]
    pub owner: Signer<'info>,
    #[account(mut, seeds = [b"saver", owner.key().as_ref()], bump = saver_account.bump)]
    pub saver_account: Account<'info, SaverAccount>,
    #[account(mut)]
    pub user_token_account: Account<'info, TokenAccount>,
    #[account(mut)]
    pub vault_token_account: Account<'info, TokenAccount>,
    pub token_program: Program<'info, Token>,
}

#[derive(Accounts)]
pub struct ClaimAnnuity<'info> {
    #[account(mut)]
    pub owner: Signer<'info>,
    #[account(mut, seeds = [b"saver", owner.key().as_ref()], bump = saver_account.bump)]
    pub saver_account: Account<'info, SaverAccount>,
    #[account(mut)]
    pub user_token_account: Account<'info, TokenAccount>,
    #[account(mut)]
    pub vault_token_account: Account<'info, TokenAccount>,
    /// CHECK: Vault authority PDA
    #[account(seeds = [b"saver_vault", owner.key().as_ref()], bump)]
    pub vault_authority: AccountInfo<'info>,
    pub token_program: Program<'info, Token>,
}

#[account]
pub struct SaverAccount {
    pub owner: Pubkey,
    pub start_time: i64,
    pub interval: i64,
    pub occurrences: u64,
    pub amount_per_occurrence: u64,
    pub claimed_occurrences: u64,
    pub total_deposited: u64,
    pub is_active: bool,
    pub bump: u8,
}

#[error_code]
pub enum SaverError {
    #[msg("Saver is inactive.")]
    SaverInactive,
    #[msg("Start time has not been reached.")]
    StartTimeNotReached,
    #[msg("All occurrences have been claimed.")]
    AllClaimsMade,
    #[msg("No claims are currently available.")]
    NoClaimsAvailable,
    #[msg("Insufficient funds in the vault.")]
    InsufficientVaultFunds,
}