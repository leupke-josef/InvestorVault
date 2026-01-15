;; title: InvestorVault
;; version: 1.0.0
;; summary: Decentralized investor voting protocol
;; description: Tokenizes shareholder rights with delegation support and on-chain vote aggregation for collective decision-making

;; =============================================
;; TRAITS
;; =============================================

;; =============================================
;; TOKEN DEFINITIONS
;; =============================================

;; Shareholder token representing voting rights
(define-fungible-token shareholder-token)

;; =============================================
;; CONSTANTS
;; =============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-NO-VOTING-POWER (err u105))
(define-constant ERR-INVALID-DELEGATION (err u106))
(define-constant ERR-SELF-DELEGATION (err u107))
(define-constant ERR-INSUFFICIENT-TOKENS (err u108))
(define-constant ERR-PROPOSAL-STILL-ACTIVE (err u109))
(define-constant ERR-INVALID-AMOUNT (err u110))
(define-constant ERR-ALREADY-EXECUTED (err u111))
(define-constant ERR-QUORUM-NOT-MET (err u112))

;; Proposal status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)

;; Vote options
(define-constant VOTE-FOR u1)
(define-constant VOTE-AGAINST u2)
(define-constant VOTE-ABSTAIN u3)

;; Protocol parameters
(define-constant PROPOSAL-DURATION u1440) ;; ~10 days in blocks (assuming ~10 min blocks)
(define-constant MIN-PROPOSAL-THRESHOLD u100) ;; Minimum tokens to create proposal
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of total supply must vote

;; =============================================
;; DATA VARIABLES
;; =============================================

;; Contract owner/admin
(define-data-var contract-owner principal tx-sender)

;; Proposal counter
(define-data-var proposal-counter uint u0)

;; Total supply tracking for quorum calculation
(define-data-var total-supply uint u0)

;; =============================================
;; DATA MAPS
;; =============================================

;; Shareholder balances and metadata
(define-map shareholders
    principal
    {
        balance: uint,
        delegated-to: (optional principal),
        delegated-power: uint  ;; Power received from others
    }
)

;; Proposals
(define-map proposals
    uint  ;; proposal-id
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        votes-abstain: uint,
        status: uint,
        executed: bool
    }
)

;; Track who voted on which proposal
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote-option: uint, vote-power: uint }
)

;; Delegation tracking
(define-map delegations
    principal  ;; delegator
    principal  ;; delegate
)

;; =============================================
;; PRIVATE FUNCTIONS
;; =============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Get effective voting power (own tokens + delegated power)
(define-private (get-effective-voting-power (voter principal))
    (let (
        (shareholder-info (default-to
            { balance: u0, delegated-to: none, delegated-power: u0 }
            (map-get? shareholders voter)
        ))
    )
        ;; If user has delegated their votes, they have 0 voting power
        (if (is-some (get delegated-to shareholder-info))
            (get delegated-power shareholder-info)  ;; Only power delegated TO them
            (+ (get balance shareholder-info) (get delegated-power shareholder-info))
        )
    )
)

;; Calculate quorum requirement
(define-private (calculate-quorum)
    (/ (* (var-get total-supply) QUORUM-PERCENTAGE) u100)
)

;; =============================================
;; PUBLIC FUNCTIONS
;; =============================================

;; Mint shareholder tokens (admin only)
(define-public (mint-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (let (
            (current-info (default-to
                { balance: u0, delegated-to: none, delegated-power: u0 }
                (map-get? shareholders recipient)
            ))
        )
            (try! (ft-mint? shareholder-token amount recipient))
            (var-set total-supply (+ (var-get total-supply) amount))
            (map-set shareholders recipient
                (merge current-info { balance: (+ (get balance current-info) amount) })
            )
            (ok amount)
        )
    )
)

;; Transfer shareholder tokens
(define-public (transfer-tokens (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (let (
            (sender-info (default-to
                { balance: u0, delegated-to: none, delegated-power: u0 }
                (map-get? shareholders sender)
            ))
            (recipient-info (default-to
                { balance: u0, delegated-to: none, delegated-power: u0 }
                (map-get? shareholders recipient)
            ))
        )
            (asserts! (>= (get balance sender-info) amount) ERR-INSUFFICIENT-TOKENS)
            (try! (ft-transfer? shareholder-token amount sender recipient))

            ;; Update sender balance
            (map-set shareholders sender
                (merge sender-info { balance: (- (get balance sender-info) amount) })
            )

            ;; Update recipient balance
            (map-set shareholders recipient
                (merge recipient-info { balance: (+ (get balance recipient-info) amount) })
            )

            (ok true)
        )
    )
)

;; Delegate voting power to another address
(define-public (delegate-votes (delegate principal))
    (begin
        (asserts! (not (is-eq tx-sender delegate)) ERR-SELF-DELEGATION)
        (let (
            (delegator-info (default-to
                { balance: u0, delegated-to: none, delegated-power: u0 }
                (map-get? shareholders tx-sender)
            ))
            (delegate-info (default-to
                { balance: u0, delegated-to: none, delegated-power: u0 }
                (map-get? shareholders delegate)
            ))
            (delegator-balance (get balance delegator-info))
        )
            (asserts! (> delegator-balance u0) ERR-NO-VOTING-POWER)

            ;; Remove previous delegation if exists
            (match (get delegated-to delegator-info)
                prev-delegate
                (let (
                    (prev-delegate-info (default-to
                        { balance: u0, delegated-to: none, delegated-power: u0 }
                        (map-get? shareholders prev-delegate)
                    ))
                )
                    (map-set shareholders prev-delegate
                        (merge prev-delegate-info
                            { delegated-power: (- (get delegated-power prev-delegate-info) delegator-balance) }
                        )
                    )
                )
                true
            )

            ;; Set new delegation
            (map-set shareholders tx-sender
                (merge delegator-info { delegated-to: (some delegate) })
            )

            ;; Add power to delegate
            (map-set shareholders delegate
                (merge delegate-info
                    { delegated-power: (+ (get delegated-power delegate-info) delegator-balance) }
                )
            )

            ;; Track delegation
            (map-set delegations tx-sender delegate)

            (ok true)
        )
    )
)

;; Revoke delegation
(define-public (revoke-delegation)
    (let (
        (delegator-info (default-to
            { balance: u0, delegated-to: none, delegated-power: u0 }
            (map-get? shareholders tx-sender)
        ))
    )
        (match (get delegated-to delegator-info)
            delegate
            (let (
                (delegate-info (default-to
                    { balance: u0, delegated-to: none, delegated-power: u0 }
                    (map-get? shareholders delegate)
                ))
                (delegator-balance (get balance delegator-info))
            )
                ;; Remove power from delegate
                (map-set shareholders delegate
                    (merge delegate-info
                        { delegated-power: (- (get delegated-power delegate-info) delegator-balance) }
                    )
                )

                ;; Clear delegation
                (map-set shareholders tx-sender
                    (merge delegator-info { delegated-to: none })
                )

                ;; Remove delegation tracking
                (map-delete delegations tx-sender)

                (ok true)
            )
            ERR-INVALID-DELEGATION
        )
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-utf8 500)))
    (let (
        (proposer-power (get-effective-voting-power tx-sender))
        (proposal-id (+ (var-get proposal-counter) u1))
    )
        (asserts! (>= proposer-power MIN-PROPOSAL-THRESHOLD) ERR-NO-VOTING-POWER)

        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height PROPOSAL-DURATION),
                votes-for: u0,
                votes-against: u0,
                votes-abstain: u0,
                status: STATUS-ACTIVE,
                executed: false
            }
        )

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Cast vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-option uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (voter-power (get-effective-voting-power tx-sender))
        (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
        ;; Validations
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
        (asserts! (> voter-power u0) ERR-NO-VOTING-POWER)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote-option: vote-option, vote-power: voter-power }
        )

        ;; Update proposal vote counts based on vote option
        (if (is-eq vote-option VOTE-FOR)
            (map-set proposals proposal-id
                (merge proposal { votes-for: (+ (get votes-for proposal) voter-power) })
            )
            (if (is-eq vote-option VOTE-AGAINST)
                (map-set proposals proposal-id
                    (merge proposal { votes-against: (+ (get votes-against proposal) voter-power) })
                )
                (map-set proposals proposal-id
                    (merge proposal { votes-abstain: (+ (get votes-abstain proposal) voter-power) })
                )
            )
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (total-votes (+ (+ (get votes-for proposal) (get votes-against proposal)) (get votes-abstain proposal)))
        (quorum (calculate-quorum))
    )
        ;; Must be active and past end block
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-STILL-ACTIVE)

        ;; Check quorum and determine outcome
        (if (< total-votes quorum)
            ;; Quorum not met - proposal rejected
            (begin
                (map-set proposals proposal-id
                    (merge proposal { status: STATUS-REJECTED })
                )
                (ok STATUS-REJECTED)
            )
            ;; Quorum met - check vote outcome
            (if (> (get votes-for proposal) (get votes-against proposal))
                (begin
                    (map-set proposals proposal-id
                        (merge proposal { status: STATUS-PASSED })
                    )
                    (ok STATUS-PASSED)
                )
                (begin
                    (map-set proposals proposal-id
                        (merge proposal { status: STATUS-REJECTED })
                    )
                    (ok STATUS-REJECTED)
                )
            )
        )
    )
)

;; Execute a passed proposal (marks as executed)
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)

        (map-set proposals proposal-id
            (merge proposal { status: STATUS-EXECUTED, executed: true })
        )

        (ok true)
    )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; =============================================
;; READ-ONLY FUNCTIONS
;; =============================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get shareholder info
(define-read-only (get-shareholder-info (shareholder principal))
    (map-get? shareholders shareholder)
)

;; Get voting power for an address
(define-read-only (get-voting-power (voter principal))
    (get-effective-voting-power voter)
)

;; Get vote details for a specific proposal and voter
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if address has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get delegation target for an address
(define-read-only (get-delegate (delegator principal))
    (map-get? delegations delegator)
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total token supply
(define-read-only (get-total-supply)
    (var-get total-supply)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Get token balance
(define-read-only (get-token-balance (account principal))
    (ft-get-balance shareholder-token account)
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (is-eq (get status proposal) STATUS-ACTIVE)
            (<= stacks-block-height (get end-block proposal))
        )
        false
    )
)

;; Get proposal vote summary
(define-read-only (get-vote-summary (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (some {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            votes-abstain: (get votes-abstain proposal),
            total-votes: (+ (+ (get votes-for proposal) (get votes-against proposal)) (get votes-abstain proposal)),
            quorum-required: (calculate-quorum),
            status: (get status proposal)
        })
        none
    )
)

;; Get quorum percentage
(define-read-only (get-quorum-percentage)
    QUORUM-PERCENTAGE
)

;; Get minimum proposal threshold
(define-read-only (get-min-proposal-threshold)
    MIN-PROPOSAL-THRESHOLD
)
