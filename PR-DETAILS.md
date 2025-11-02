## Summary

Implements core smart contracts for the Curiosity-Exchange platform - a decentralized marketplace where questions trade for micro-explanations on the Stacks blockchain.

## Changes

### New Contracts

**question-liquidity-pool.clar** (273 lines)
- Expert registration with domain specialization
- Question submission with STX bounty escrow
- Expert-question matching system
- Answer submission and validation
- Automated bounty distribution

**explanation-bonding-curve.clar** (365 lines)
- Dynamic pricing based on expert rarity and demand
- Expert performance tracking and reputation scoring
- Domain-specific pricing adjustments
- Platform fee management
- Rating system for quality control

### Key Features

#### Question Liquidity Pool
- **Expert Registration**: Experts register with up to 10 domain specializations
- **Question Submission**: Users post questions with minimum 1 STX bounty held in escrow
- **Smart Matching**: Questions matched to experts by domain expertise
- **Reputation System**: Tracks expert performance (total answers, earnings, reputation score)
- **Secure Payments**: Bounty automatically transferred on answer submission

#### Explanation Bonding Curve
- **Rarity-Based Pricing**: Prices adjust based on expert scarcity in each domain
  - Very rare (<5 experts): 3x multiplier
  - Rare (5-20 experts): 2x multiplier  
  - Uncommon (20-50 experts): 1.5x multiplier
  - Common (>50 experts): 1x multiplier
- **Demand Mechanism**: Prices increase by 5% per request to popular experts
- **Quality Incentives**: 1-5 star rating system affects expert pricing
- **Platform Sustainability**: 5% platform fee (adjustable by owner)

## Technical Details

### Data Structures

**question-liquidity-pool**
- Questions map: Stores question content, domain, bounty, claim status
- Experts map: Tracks expert domains, stats, and reputation
- Domain-experts map: Counts experts per domain
- Question-claims map: Records claim timestamps

**explanation-bonding-curve**
- Expert-pricing map: Base rates, demand multipliers, rarity scores
- Domain-pricing map: Domain-level pricing and demand factors
- Explanations map: Request records with ratings and completion status
- Expert-performance map: Period-based performance metrics

### Security Considerations

- Escrow system prevents bounty theft
- Expert verification required before claiming questions
- Only question owners can rate explanations
- Status checks prevent duplicate claims/answers
- Owner-only platform fee adjustments (max 10%)

### Constants

- Minimum bounty: 1,000,000 microSTX (1 STX)
- Base explanation price: 500,000 microSTX (0.5 STX)
- Maximum rating: 5 stars
- Default platform fee: 5%

## Testing

Contracts pass `clarinet check` with 11 warnings (unchecked data usage - standard for user inputs).

## Contract Interaction Flow

1. Expert registers with domain expertise
2. Domain pricing initialized based on expert count
3. User submits question with bounty
4. Expert claims question in their domain
5. Expert submits answer
6. Bounty transferred to expert
7. User rates answer quality
8. Expert pricing adjusts based on rating and demand

## Future Enhancements

- Multi-sig validation for dispute resolution
- Advanced reputation algorithms with decay
- Cross-contract integrations
- Time-based claim expiration
- Batch question processing
- Expert staking mechanisms

## Dependencies

- Stacks blockchain
- Clarinet 2.x
- Clarity language

## Lines of Code

- question-liquidity-pool.clar: 273 lines
- explanation-bonding-curve.clar: 365 lines
- **Total: 638 lines of production Clarity code**
