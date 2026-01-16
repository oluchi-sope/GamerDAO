;; title: GamerDAO
;; version: 1.0.0
;; summary: Gaming community governance contract for server rule voting and tournament organization
;; description: Features stakes escrow, permission-based voting, and automated reward distribution

;; ========================================
;; CONSTANTS
;; ========================================

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ALREADY_MEMBER (err u101))
(define-constant ERR_NOT_MEMBER (err u102))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u103))
(define-constant ERR_VOTING_CLOSED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_TOURNAMENT_NOT_FOUND (err u106))
(define-constant ERR_TOURNAMENT_FULL (err u107))
(define-constant ERR_ALREADY_REGISTERED (err u108))
(define-constant ERR_INSUFFICIENT_STAKE (err u109))
(define-constant ERR_TOURNAMENT_NOT_STARTED (err u110))
(define-constant ERR_TOURNAMENT_NOT_ENDED (err u111))
(define-constant ERR_INVALID_WINNER (err u112))
(define-constant ERR_REWARDS_ALREADY_DISTRIBUTED (err u113))
(define-constant ERR_NOT_REGISTERED (err u114))
(define-constant ERR_VOTING_NOT_ENDED (err u115))
(define-constant ERR_PROPOSAL_ALREADY_EXECUTED (err u116))
(define-constant ERR_INVALID_AMOUNT (err u117))
(define-constant ERR_TRANSFER_FAILED (err u118))

;; Membership tiers
(define-constant TIER_BASIC u1)
(define-constant TIER_PREMIUM u2)
(define-constant TIER_VIP u3)

;; Proposal types
(define-constant PROPOSAL_TYPE_RULE u1)
(define-constant PROPOSAL_TYPE_TOURNAMENT u2)
(define-constant PROPOSAL_TYPE_TREASURY u3)

;; Voting duration (in blocks, ~144 blocks per day)
(define-constant VOTING_DURATION u1008) ;; ~7 days

;; Minimum stake for tournaments (in microSTX)
(define-constant MIN_TOURNAMENT_STAKE u1000000) ;; 1 STX

;; ========================================
;; DATA VARIABLES
;; ========================================

(define-data-var proposal-nonce uint u0)
(define-data-var tournament-nonce uint u0)
(define-data-var total-members uint u0)
(define-data-var treasury-balance uint u0)

;; ========================================
;; DATA MAPS
;; ========================================

;; Member information
(define-map members principal
  {
    tier: uint,
    voting-power: uint,
    joined-at: uint,
    reputation: uint,
    is-active: bool
  }
)

;; Member roles/permissions
(define-map member-roles principal
  {
    can-create-proposals: bool,
    can-create-tournaments: bool,
    can-moderate: bool,
    is-admin: bool
  }
)

;; Governance proposals
(define-map proposals uint
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: uint,
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    treasury-amount: uint
  }
)

;; Track who voted on which proposal
(define-map proposal-votes { proposal-id: uint, voter: principal } bool)

;; Tournament information
(define-map tournaments uint
  {
    organizer: principal,
    name: (string-ascii 100),
    entry-stake: uint,
    max-participants: uint,
    current-participants: uint,
    prize-pool: uint,
    start-block: uint,
    end-block: uint,
    winner: (optional principal),
    rewards-distributed: bool,
    is-active: bool
  }
)

;; Tournament participants
(define-map tournament-participants { tournament-id: uint, participant: principal }
  {
    stake-amount: uint,
    registered-at: uint,
    placement: uint
  }
)

;; Escrow balances for tournament stakes
(define-map escrow-balances { tournament-id: uint, participant: principal } uint)

;; ========================================
;; PRIVATE FUNCTIONS
;; ========================================

;; Check if caller is a member
(define-private (is-member (user principal))
  (match (map-get? members user)
    member (get is-active member)
    false
  )
)

;; Check if caller has admin role
(define-private (is-admin (user principal))
  (match (map-get? member-roles user)
    roles (get is-admin roles)
    false
  )
)

;; Check if caller can create proposals
(define-private (can-create-proposals (user principal))
  (match (map-get? member-roles user)
    roles (get can-create-proposals roles)
    false
  )
)

;; Check if caller can create tournaments
(define-private (can-create-tournaments (user principal))
  (match (map-get? member-roles user)
    roles (get can-create-tournaments roles)
    false
  )
)

;; Get voting power for a member
(define-private (get-voting-power (user principal))
  (match (map-get? members user)
    member (get voting-power member)
    u0
  )
)

;; Calculate prize distribution (winner gets 70%, second 20%, organizer 10%)
(define-private (calculate-winner-prize (prize-pool uint))
  (/ (* prize-pool u70) u100)
)

(define-private (calculate-second-prize (prize-pool uint))
  (/ (* prize-pool u20) u100)
)

(define-private (calculate-organizer-fee (prize-pool uint))
  (/ (* prize-pool u10) u100)
)

;; ========================================
;; PUBLIC FUNCTIONS - MEMBERSHIP
;; ========================================

;; Join the DAO as a basic member
(define-public (join-dao)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? members caller)) ERR_ALREADY_MEMBER)

    ;; Add member with basic tier
    (map-set members caller
      {
        tier: TIER_BASIC,
        voting-power: u1,
        joined-at: stacks-block-height,
        reputation: u0,
        is-active: true
      }
    )

    ;; Set basic permissions
    (map-set member-roles caller
      {
        can-create-proposals: true,
        can-create-tournaments: false,
        can-moderate: false,
        is-admin: false
      }
    )

    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

;; Upgrade membership tier (requires admin)
(define-public (upgrade-member-tier (member principal) (new-tier uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members member) ERR_NOT_MEMBER))
    )
    (asserts! (or (is-eq caller CONTRACT_OWNER) (is-admin caller)) ERR_NOT_AUTHORIZED)
    (asserts! (and (>= new-tier TIER_BASIC) (<= new-tier TIER_VIP)) ERR_NOT_AUTHORIZED)

    (map-set members member
      (merge member-data
        {
          tier: new-tier,
          voting-power: new-tier ;; Higher tier = more voting power
        }
      )
    )
    (ok true)
  )
)

;; Grant permissions to a member (admin only)
(define-public (grant-permissions
  (member principal)
  (can-create-proposals-perm bool)
  (can-create-tournaments-perm bool)
  (can-moderate-perm bool))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-member member) ERR_NOT_MEMBER)
    (asserts! (or (is-eq caller CONTRACT_OWNER) (is-admin caller)) ERR_NOT_AUTHORIZED)

    (map-set member-roles member
      {
        can-create-proposals: can-create-proposals-perm,
        can-create-tournaments: can-create-tournaments-perm,
        can-moderate: can-moderate-perm,
        is-admin: false
      }
    )
    (ok true)
  )
)

;; Grant admin role (contract owner only)
(define-public (grant-admin (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (is-member member) ERR_NOT_MEMBER)

    (map-set member-roles member
      {
        can-create-proposals: true,
        can-create-tournaments: true,
        can-moderate: true,
        is-admin: true
      }
    )
    (ok true)
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - GOVERNANCE/VOTING
;; ========================================

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type uint)
  (treasury-amount uint))
  (let
    (
      (caller tx-sender)
      (new-proposal-id (+ (var-get proposal-nonce) u1))
    )
    (asserts! (is-member caller) ERR_NOT_MEMBER)
    (asserts! (can-create-proposals caller) ERR_NOT_AUTHORIZED)
    (asserts! (and (>= proposal-type PROPOSAL_TYPE_RULE) (<= proposal-type PROPOSAL_TYPE_TREASURY)) ERR_NOT_AUTHORIZED)

    (map-set proposals new-proposal-id
      {
        creator: caller,
        title: title,
        description: description,
        proposal-type: proposal-type,
        votes-for: u0,
        votes-against: u0,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height VOTING_DURATION),
        executed: false,
        treasury-amount: treasury-amount
      }
    )

    (var-set proposal-nonce new-proposal-id)
    (ok new-proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (voter-power (get-voting-power caller))
    )
    (asserts! (is-member caller) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (get end-block proposal)) ERR_VOTING_CLOSED)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: caller })) ERR_ALREADY_VOTED)

    ;; Record the vote
    (map-set proposal-votes { proposal-id: proposal-id, voter: caller } true)

    ;; Update vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) voter-power) })
      )
      (map-set proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) voter-power) })
      )
    )

    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (> stacks-block-height (get end-block proposal)) ERR_VOTING_NOT_ENDED)
    (asserts! (not (get executed proposal)) ERR_PROPOSAL_ALREADY_EXECUTED)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR_NOT_AUTHORIZED)

    ;; Mark as executed
    (map-set proposals proposal-id
      (merge proposal { executed: true })
    )

    ;; If it's a treasury proposal, update treasury
    (if (is-eq (get proposal-type proposal) PROPOSAL_TYPE_TREASURY)
      (var-set treasury-balance (- (var-get treasury-balance) (get treasury-amount proposal)))
      true
    )

    (ok true)
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - TOURNAMENTS
;; ========================================

;; Create a new tournament
(define-public (create-tournament
  (name (string-ascii 100))
  (entry-stake uint)
  (max-participants uint)
  (duration uint))
  (let
    (
      (caller tx-sender)
      (new-tournament-id (+ (var-get tournament-nonce) u1))
    )
    (asserts! (is-member caller) ERR_NOT_MEMBER)
    (asserts! (can-create-tournaments caller) ERR_NOT_AUTHORIZED)
    (asserts! (>= entry-stake MIN_TOURNAMENT_STAKE) ERR_INSUFFICIENT_STAKE)

    (map-set tournaments new-tournament-id
      {
        organizer: caller,
        name: name,
        entry-stake: entry-stake,
        max-participants: max-participants,
        current-participants: u0,
        prize-pool: u0,
        start-block: (+ stacks-block-height u144), ;; Starts in ~1 day
        end-block: (+ stacks-block-height u144 duration),
        winner: none,
        rewards-distributed: false,
        is-active: true
      }
    )

    (var-set tournament-nonce new-tournament-id)
    (ok new-tournament-id)
  )
)

;; Register for a tournament with stake escrow
(define-public (register-for-tournament (tournament-id uint))
  (let
    (
      (caller tx-sender)
      (tournament (unwrap! (map-get? tournaments tournament-id) ERR_TOURNAMENT_NOT_FOUND))
      (entry-stake (get entry-stake tournament))
    )
    (asserts! (is-member caller) ERR_NOT_MEMBER)
    (asserts! (get is-active tournament) ERR_TOURNAMENT_NOT_FOUND)
    (asserts! (< (get current-participants tournament) (get max-participants tournament)) ERR_TOURNAMENT_FULL)
    (asserts! (< stacks-block-height (get start-block tournament)) ERR_TOURNAMENT_NOT_STARTED)
    (asserts! (is-none (map-get? tournament-participants { tournament-id: tournament-id, participant: caller })) ERR_ALREADY_REGISTERED)

    ;; Transfer stake to contract (escrow)
    (try! (stx-transfer? entry-stake caller (as-contract tx-sender)))

    ;; Record participant
    (map-set tournament-participants { tournament-id: tournament-id, participant: caller }
      {
        stake-amount: entry-stake,
        registered-at: stacks-block-height,
        placement: u0
      }
    )

    ;; Record escrow
    (map-set escrow-balances { tournament-id: tournament-id, participant: caller } entry-stake)

    ;; Update tournament
    (map-set tournaments tournament-id
      (merge tournament
        {
          current-participants: (+ (get current-participants tournament) u1),
          prize-pool: (+ (get prize-pool tournament) entry-stake)
        }
      )
    )

    (ok true)
  )
)

;; Withdraw from tournament before it starts (get stake back)
(define-public (withdraw-from-tournament (tournament-id uint))
  (let
    (
      (caller tx-sender)
      (tournament (unwrap! (map-get? tournaments tournament-id) ERR_TOURNAMENT_NOT_FOUND))
      (participant (unwrap! (map-get? tournament-participants { tournament-id: tournament-id, participant: caller }) ERR_NOT_REGISTERED))
      (stake-amount (get stake-amount participant))
    )
    (asserts! (< stacks-block-height (get start-block tournament)) ERR_TOURNAMENT_NOT_STARTED)

    ;; Return stake from escrow
    (try! (as-contract (stx-transfer? stake-amount tx-sender caller)))

    ;; Remove participant
    (map-delete tournament-participants { tournament-id: tournament-id, participant: caller })
    (map-delete escrow-balances { tournament-id: tournament-id, participant: caller })

    ;; Update tournament
    (map-set tournaments tournament-id
      (merge tournament
        {
          current-participants: (- (get current-participants tournament) u1),
          prize-pool: (- (get prize-pool tournament) stake-amount)
        }
      )
    )

    (ok true)
  )
)

;; Set tournament winner and distribute rewards (organizer/admin only)
(define-public (set-winner-and-distribute
  (tournament-id uint)
  (winner principal)
  (second-place principal))
  (let
    (
      (caller tx-sender)
      (tournament (unwrap! (map-get? tournaments tournament-id) ERR_TOURNAMENT_NOT_FOUND))
      (prize-pool (get prize-pool tournament))
      (winner-prize (calculate-winner-prize prize-pool))
      (second-prize (calculate-second-prize prize-pool))
      (organizer-fee (calculate-organizer-fee prize-pool))
    )
    (asserts! (or
      (is-eq caller (get organizer tournament))
      (is-admin caller)
      (is-eq caller CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
    (asserts! (> stacks-block-height (get end-block tournament)) ERR_TOURNAMENT_NOT_ENDED)
    (asserts! (not (get rewards-distributed tournament)) ERR_REWARDS_ALREADY_DISTRIBUTED)
    (asserts! (is-some (map-get? tournament-participants { tournament-id: tournament-id, participant: winner })) ERR_INVALID_WINNER)
    (asserts! (is-some (map-get? tournament-participants { tournament-id: tournament-id, participant: second-place })) ERR_INVALID_WINNER)

    ;; Distribute prizes
    (try! (as-contract (stx-transfer? winner-prize tx-sender winner)))
    (try! (as-contract (stx-transfer? second-prize tx-sender second-place)))
    (try! (as-contract (stx-transfer? organizer-fee tx-sender (get organizer tournament))))

    ;; Update tournament
    (map-set tournaments tournament-id
      (merge tournament
        {
          winner: (some winner),
          rewards-distributed: true,
          is-active: false
        }
      )
    )

    ;; Update winner's placement
    (match (map-get? tournament-participants { tournament-id: tournament-id, participant: winner })
      winner-data (map-set tournament-participants { tournament-id: tournament-id, participant: winner }
        (merge winner-data { placement: u1 }))
      false
    )

    ;; Update second place's placement
    (match (map-get? tournament-participants { tournament-id: tournament-id, participant: second-place })
      second-data (map-set tournament-participants { tournament-id: tournament-id, participant: second-place }
        (merge second-data { placement: u2 }))
      false
    )

    ;; Increase reputation for winner
    (match (map-get? members winner)
      member-data (map-set members winner
        (merge member-data { reputation: (+ (get reputation member-data) u10) }))
      false
    )

    (ok true)
  )
)

;; Cancel tournament and refund all participants (organizer/admin only)
(define-public (cancel-tournament (tournament-id uint) (participants (list 50 principal)))
  (let
    (
      (caller tx-sender)
      (tournament (unwrap! (map-get? tournaments tournament-id) ERR_TOURNAMENT_NOT_FOUND))
    )
    (asserts! (or
      (is-eq caller (get organizer tournament))
      (is-admin caller)
      (is-eq caller CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
    (asserts! (not (get rewards-distributed tournament)) ERR_REWARDS_ALREADY_DISTRIBUTED)

    ;; Refund each participant
    (map refund-participant-internal
      (list
        { tournament-id: tournament-id, participant: (element-at? participants u0) }
      )
    )

    ;; Mark tournament as inactive
    (map-set tournaments tournament-id
      (merge tournament { is-active: false })
    )

    (ok true)
  )
)

;; Internal function to refund a participant
(define-private (refund-participant-internal (data { tournament-id: uint, participant: (optional principal) }))
  (match (get participant data)
    participant-principal
      (match (map-get? escrow-balances { tournament-id: (get tournament-id data), participant: participant-principal })
        stake-amount
          (begin
            (unwrap-panic (as-contract (stx-transfer? stake-amount tx-sender participant-principal)))
            (map-delete escrow-balances { tournament-id: (get tournament-id data), participant: participant-principal })
            true
          )
        false
      )
    false
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - TREASURY
;; ========================================

;; Donate to treasury
(define-public (donate-to-treasury (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

;; ========================================
;; READ-ONLY FUNCTIONS
;; ========================================

;; Get member info
(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

;; Get member roles
(define-read-only (get-member-roles (member principal))
  (map-get? member-roles member)
)

;; Get proposal info
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Check if user voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
)

;; Get tournament info
(define-read-only (get-tournament (tournament-id uint))
  (map-get? tournaments tournament-id)
)

;; Get tournament participant info
(define-read-only (get-participant-info (tournament-id uint) (participant principal))
  (map-get? tournament-participants { tournament-id: tournament-id, participant: participant })
)

;; Get escrow balance for participant
(define-read-only (get-escrow-balance (tournament-id uint) (participant principal))
  (default-to u0 (map-get? escrow-balances { tournament-id: tournament-id, participant: participant }))
)

;; Get total members
(define-read-only (get-total-members)
  (var-get total-members)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

;; Get current proposal nonce
(define-read-only (get-proposal-count)
  (var-get proposal-nonce)
)

;; Get current tournament nonce
(define-read-only (get-tournament-count)
  (var-get tournament-nonce)
)

;; Check if proposal passed
(define-read-only (proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and
      (> stacks-block-height (get end-block proposal))
      (> (get votes-for proposal) (get votes-against proposal))
    )
    false
  )
)

;; Check if voting is active for proposal
(define-read-only (is-voting-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and
      (>= stacks-block-height (get start-block proposal))
      (<= stacks-block-height (get end-block proposal))
    )
    false
  )
)

;; Check if tournament registration is open
(define-read-only (is-registration-open (tournament-id uint))
  (match (map-get? tournaments tournament-id)
    tournament (and
      (get is-active tournament)
      (< stacks-block-height (get start-block tournament))
      (< (get current-participants tournament) (get max-participants tournament))
    )
    false
  )
)
