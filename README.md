# Peekgoose - Disaster Response Coordination Protocol

A decentralized platform built on the Stacks blockchain for coordinating emergency resource allocation during disasters. Peekgoose enables transparent crowdfunding, reputation-based volunteer coordination, and automated resource distribution with multi-signature verification to ensure accountability during crisis situations.

## Overview

Peekgoose addresses the critical challenges of disaster response coordination by leveraging blockchain technology to create a transparent, efficient, and accountable system for emergency resource management. The platform combines crowdfunding mechanisms with reputation systems and governance protocols to ensure resources reach those who need them most during emergencies.

## Core Features

### Disaster Declaration and Verification

- **Multi-source Disaster Reporting**: Anyone can declare a disaster, providing details about location, type, and severity
- **Community and Oracle Verification**: Disasters require verification from authorized oracles or high-reputation community members
- **Severity Scaling**: 1-5 scale for disaster severity assessment
- **Status Tracking**: Comprehensive lifecycle management from pending through active to resolved
- **Transparent History**: All disaster declarations are permanently recorded on-chain

### Crowdfunding and Donations

- **Direct STX Contributions**: Donors contribute directly to specific disaster relief funds
- **Minimum Donation Threshold**: 1 STX minimum to prevent spam
- **Donor Tracking**: Complete history of contributions per donor and per disaster
- **Reputation Rewards**: Donors earn reputation points proportional to their contributions
- **Transparent Fund Management**: All funds are tracked on-chain with public visibility

### Resource Request System

- **Reputation-Gated Requests**: Minimum 10 reputation points required to submit requests
- **Urgency Classification**: 1-5 urgency scale for prioritizing resource allocation
- **Multi-Signature Approval**: Requires minimum 3 verifier approvals with 60% approval threshold
- **Automated Fulfillment**: Resources automatically distributed when approval criteria met
- **Request Status Tracking**: Complete lifecycle visibility from pending to fulfilled

### Reputation System

The platform implements a comprehensive reputation system that rewards positive contributions:

- **Verification Rewards**: 5 points for verifying disasters
- **Volunteer Rewards**: 3 points for resource delivery
- **Donation Rewards**: Points proportional to donation amount
- **Activity Tracking**: Complete history of disasters helped, resources delivered, and verifications made
- **Reputation-Based Privileges**: Higher reputation unlocks additional platform capabilities

### Emergency Operations

- **Time-Locked Releases**: Emergency fund releases with 144-block timelock (~24 hours)
- **High-Reputation Override**: Users with 100+ reputation can initiate emergency releases
- **Oracle Authorization**: Authorized oracles can fast-track critical resource deployment
- **Secure Execution**: Multi-step process prevents unauthorized fund access

### Governance and Administration

- **Oracle Management**: Contract owner can authorize trusted oracles for verification
- **Disaster Resolution**: Creators or high-reputation members can mark disasters as resolved
- **Fund Withdrawal**: Disaster creators can withdraw remaining funds after resolution
- **Withdrawal Tracking**: Complete audit trail of all fund movements

## Technical Architecture

### Smart Contract Structure

The Peekgoose contract is organized into several key components:

**Data Storage**
- Disaster records with comprehensive metadata
- Resource request tracking with approval workflow
- Donation history per donor and disaster
- Reputation scores with activity metrics
- Verification tracking for disasters and requests
- Emergency release management with timelocks

**Constants and Configuration**
- Status codes for disasters and requests
- Minimum thresholds for donations and reputation
- Governance parameters for approval thresholds
- Timelock periods for emergency releases

**Access Control**
- Contract owner privileges for oracle management
- Reputation-based feature access
- Multi-signature verification requirements

### Key Functions

#### Disaster Management

**declare-disaster**
```clarity
(declare-disaster title location disaster-type severity)
```
Creates a new disaster declaration with specified parameters. Returns disaster ID.

**verify-disaster**
```clarity
(verify-disaster disaster-id)
```
Verifies a disaster declaration. Requires oracle authorization or 50+ reputation. After 3 verifications, disaster becomes active.

**donate-to-disaster**
```clarity
(donate-to-disaster disaster-id amount)
```
Contributes STX to a specific disaster relief fund. Updates donor tracking and reputation.

**resolve-disaster**
```clarity
(resolve-disaster disaster-id)
```
Marks a disaster as resolved. Authorized for disaster creator, high-reputation members, or contract owner.

#### Resource Requests

**create-resource-request**
```clarity
(create-resource-request disaster-id resource-type amount urgency)
```
Submits a resource request for a specific disaster. Requires 10+ reputation.

**vote-on-request**
```clarity
(vote-on-request request-id approve)
```
Casts an approval or rejection vote on a resource request. Requires 20+ reputation.

**approve-and-allocate**
```clarity
(approve-and-allocate request-id)
```
Finalizes an approved request and transfers funds to requester. Requires 3+ verifications and 60%+ approval rate.

#### Emergency Operations

**create-emergency-release**
```clarity
(create-emergency-release disaster-id amount recipient)
```
Initiates a time-locked emergency fund release. Requires 100+ reputation or oracle status.

**execute-emergency-release**
```clarity
(execute-emergency-release release-id)
```
Executes an emergency release after timelock expires. Transfers funds to designated recipient.

#### Administrative Functions

**add-authorized-oracle**
```clarity
(add-authorized-oracle oracle)
```
Authorizes a principal as a trusted oracle. Owner only.

**remove-authorized-oracle**
```clarity
(remove-authorized-oracle oracle)
```
Removes oracle authorization. Owner only.

**withdraw-remaining-funds**
```clarity
(withdraw-remaining-funds disaster-id)
```
Withdraws unallocated funds after disaster resolution. Creator only.

### Read-Only Functions

The contract provides comprehensive read-only functions for querying state:

- `get-disaster`: Retrieve disaster details by ID
- `get-resource-request`: Retrieve request details by ID
- `get-donation-info`: Get donor contribution history
- `get-reputation`: Retrieve reputation score and activity metrics
- `is-authorized-oracle`: Check oracle authorization status
- `get-platform-stats`: Get aggregate platform statistics
- `get-withdrawal-info`: View withdrawal tracking data
- `get-emergency-release`: Retrieve emergency release details
- `get-available-funds`: Calculate unallocated disaster funds

## Economic Model

### Donation Economics

- **Minimum Contribution**: 1 STX (1,000,000 microSTX)
- **Reputation Conversion**: 1 STX = 1 reputation point
- **No Platform Fees**: 100% of donations go to disaster relief
- **Direct Distribution**: Funds transfer directly to approved requesters

### Reputation Economics

Reputation serves as social capital within the platform:

- **Verification Rights**: 50+ reputation enables disaster verification
- **Request Rights**: 10+ reputation enables resource requests
- **Voting Rights**: 20+ reputation enables request voting
- **Emergency Powers**: 100+ reputation enables emergency releases
- **Compound Growth**: Active participation compounds reputation over time

### Resource Allocation

Resources are allocated based on a democratic governance model:

- **Minimum Verifiers**: 3 independent verifications required
- **Approval Threshold**: 60% approval rate for request fulfillment
- **First-Come-First-Served**: Requests processed in order when criteria met
- **Urgency Weighting**: Higher urgency requests prioritized in manual reviews

## Security Features

### Multi-Signature Verification

All resource distributions require multiple independent verifications to prevent fraud:

- Disaster verification requires 3+ independent confirmations
- Resource requests require 3+ approvals with 60%+ majority
- One verifier per disaster/request prevents Sybil attacks

### Time-Lock Mechanisms

Emergency releases include mandatory waiting periods:

- 144-block timelock (~24 hours) for emergency fund releases
- Provides time for community review and potential intervention
- Prevents impulsive or unauthorized fund access

### Reputation Requirements

Graduated access control based on earned reputation:

- New users can donate and build reputation
- Established users can submit requests and vote
- High-reputation users can verify and manage emergencies
- Prevents spam and ensures quality participation

### Withdrawal Tracking

Complete audit trail for all fund movements:

- Per-recipient withdrawal tracking
- Historical record of all withdrawals
- Rate limiting capabilities through tracked history
- Transparent fund allocation visible to all stakeholders

### Oracle Authorization

Centralized trust for critical verification:

- Contract owner authorizes trusted oracles
- Oracles can fast-track disaster verification
- Multiple oracle system prevents single point of failure
- Oracle removal capability maintains system integrity

## Use Cases

### Natural Disaster Response

**Hurricane Relief Coordination**
1. Local responder declares hurricane disaster
2. Community members and oracles verify the event
3. Donors worldwide contribute STX to relief fund
4. On-ground volunteers submit resource requests (food, water, medical supplies)
5. Community votes to approve legitimate requests
6. Funds automatically distributed to approved volunteers
7. Disaster resolved after recovery, remaining funds withdrawn

**Earthquake Emergency**
1. First responder declares earthquake with high severity
2. Authorized oracle immediately verifies for rapid activation
3. Emergency release created for urgent medical supplies
4. After timelock, critical supplies funded and deployed
5. Regular resource requests processed through standard approval
6. Complete transparency in fund usage maintained

### Humanitarian Crisis Management

**Refugee Support**
1. Aid organization declares refugee crisis
2. Multiple verification sources confirm situation
3. International donors contribute to relief fund
4. Local coordinators request resources (shelter, food, education)
5. High-reputation validators approve requests based on urgency
6. Resources distributed to vetted recipients
7. Ongoing tracking of resource deployment and impact

**Food Security Emergency**
1. Community leader declares food shortage
2. Verification process confirms crisis severity
3. Donations collected from global supporters
4. Local distribution centers request food supplies
5. Community governance ensures equitable distribution
6. Reputation rewards incentivize honest participation

### Community Disaster Preparedness

**Wildfire Prevention and Response**
1. Regional authority declares wildfire threat
2. Verification activates preparedness fund
3. Pre-positioned resource requests for firefighting equipment
4. Rapid approval and deployment when fires occur
5. Post-event resolution and accounting
6. Lessons learned inform future preparedness

## Integration Guide

### Deploying the Contract

Deploy the Peekgoose contract to the Stacks blockchain:

```bash
clarinet contract deploy peekgoose
```

The deployer becomes the contract owner and first authorized oracle.

### Interacting with the Contract

**For Donors**
```clarity
;; Donate 10 STX to disaster #1
(contract-call? .peekgoose donate-to-disaster u1 u10000000)
```

**For Disaster Responders**
```clarity
;; Declare a new disaster
(contract-call? .peekgoose declare-disaster 
  "Hurricane Damage" 
  "Coastal Region" 
  "Hurricane" 
  u5)

;; Create resource request
(contract-call? .peekgoose create-resource-request 
  u1 
  "Medical Supplies" 
  u5000000 
  u4)
```

**For Verifiers**
```clarity
;; Verify a disaster
(contract-call? .peekgoose verify-disaster u1)

;; Vote on resource request
(contract-call? .peekgoose vote-on-request u1 true)
```

**For Emergency Coordinators**
```clarity
;; Create emergency release
(contract-call? .peekgoose create-emergency-release 
  u1 
  u3000000 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Execute after timelock
(contract-call? .peekgoose execute-emergency-release u1)
```

### Querying Contract State

**Check Disaster Status**
```clarity
(contract-call? .peekgoose get-disaster u1)
```

**View Platform Statistics**
```clarity
(contract-call? .peekgoose get-platform-stats)
```

**Check User Reputation**
```clarity
(contract-call? .peekgoose get-reputation 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Calculate Available Funds**
```clarity
(contract-call? .peekgoose get-available-funds u1)
```

### Building Frontend Applications

Frontend applications can integrate with Peekgoose to provide user-friendly interfaces:

**Disaster Dashboard**
- Display active disasters with real-time funding status
- Show verification progress and community engagement
- Provide donation interface with STX wallet integration
- Visualize resource allocation and distribution

**Volunteer Portal**
- Reputation tracking and achievement system
- Resource request submission interface
- Voting dashboard for request approval
- Activity history and impact metrics

**Emergency Coordinator Interface**
- Emergency release management
- Oracle verification tools
- Disaster resolution workflow
- Fund withdrawal and accounting

## Future Enhancements

### Proposed Features

**Cross-Chain Integration**
- Accept donations from multiple blockchains
- Bridge assets to Stacks for unified fund management
- Expand donor base beyond Stacks ecosystem

**Advanced Governance**
- Quadratic voting for resource allocation
- Delegation mechanisms for voting power
- Treasury management for platform sustainability

**Enhanced Verification**
- IoT sensor integration for automated disaster detection
- Satellite imagery verification
- Social media sentiment analysis for crisis detection

**Resource Marketplace**
- Connect resource suppliers with disaster zones
- Dynamic pricing based on urgency and availability
- Supply chain tracking and verification

**Insurance Integration**
- Parametric insurance triggers for automatic fund release
- Risk assessment and mitigation strategies
- Premium collection and claims processing

**Impact Reporting**
- Automated impact metrics and success tracking
- Beneficiary feedback collection
- Long-term recovery monitoring

### Scaling Considerations

**Layer 2 Solutions**
- Move high-frequency operations to Layer 2
- Reduce transaction costs for small donations
- Maintain security through periodic settlement

**Sharding Strategy**
- Separate disaster pools into independent contracts
- Reduce congestion during major events
- Maintain interoperability through common interfaces

**Caching and Indexing**
- Off-chain indexing for faster queries
- Event-based update systems
- GraphQL API for complex queries

## Governance

### Oracle Selection

Oracles play a critical role in disaster verification. Selection criteria include:

- Established reputation in disaster response
- Geographic distribution for global coverage
- Technical capability for blockchain interaction
- Independence from political or commercial interests
- Commitment to transparency and accountability

### Parameter Updates

Key governance parameters may require updates over time:

- Minimum reputation thresholds
- Approval percentages
- Timelock durations
- Donation minimums

Updates should be proposed through community governance mechanisms and implemented through contract upgrades or migration to new contract versions.

### Dispute Resolution

Dispute resolution mechanisms for contentious situations:

1. Community voting on disputed requests
2. Oracle review for emergency interventions
3. Transparent documentation of all decisions
4. Appeal process for rejected requests
5. Reputation penalties for bad actors

## Testing Strategy

### Unit Testing

Test individual functions in isolation:

- Disaster declaration and verification
- Donation processing and tracking
- Resource request creation and approval
- Emergency release lifecycle
- Reputation calculation and updates

### Integration Testing

Test complete workflows end-to-end:

- Full disaster lifecycle from declaration to resolution
- Multi-user interaction scenarios
- Edge cases and error conditions
- Concurrent operation handling

### Security Testing

Verify security properties:

- Access control enforcement
- Numerical overflow/underflow prevention
- Reentrancy protection
- Time-lock bypass attempts
- Sybil attack resistance

### Load Testing

Assess performance under stress:

- Multiple simultaneous disasters
- High-volume donation processing
- Concurrent resource requests
- Large-scale voting operations
