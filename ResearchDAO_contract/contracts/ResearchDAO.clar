;; title: ResearchDAO
;; version: 1.0.0
;; summary: On-chain voting platform for research publication decisions and conference presentation selection
;; description: Multi-reviewer consensus system with delegation support for academic research governance

;; ============================================
;; Constants
;; ============================================

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REVIEWER (err u101))
(define-constant ERR-NOT-REVIEWER (err u102))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-VOTING-CLOSED (err u105))
(define-constant ERR-INVALID-PROPOSAL-TYPE (err u106))
(define-constant ERR-ALREADY-DELEGATED (err u107))
(define-constant ERR-SELF-DELEGATION (err u108))
(define-constant ERR-DELEGATION-NOT-FOUND (err u109))
(define-constant ERR-PROPOSAL-ALREADY-FINALIZED (err u110))
(define-constant ERR-VOTING-NOT-ENDED (err u111))
(define-constant ERR-INVALID-TITLE (err u112))
(define-constant ERR-INVALID-DESCRIPTION (err u113))
(define-constant ERR-CIRCULAR-DELEGATION (err u114))

;; Proposal types
(define-constant PROPOSAL-TYPE-PUBLICATION u1)
(define-constant PROPOSAL-TYPE-CONFERENCE u2)

;; Voting options
(define-constant VOTE-APPROVE u1)
(define-constant VOTE-REJECT u2)
(define-constant VOTE-ABSTAIN u3)

;; Proposal status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)

;; Voting duration in blocks (approximately 7 days at 10 min/block)
(define-constant VOTING-DURATION u1008)

;; Minimum reviewers required for consensus
(define-constant MIN-REVIEWERS-FOR-CONSENSUS u3)

;; ============================================
;; Data Variables
;; ============================================

;; Counter for proposal IDs
(define-data-var proposal-counter uint u0)

;; Total number of registered reviewers
(define-data-var total-reviewers uint u0)

;; ============================================
;; Data Maps
;; ============================================

;; Registered reviewers with their voting power
(define-map reviewers
    principal
    {
        voting-power: uint,
        reviews-completed: uint,
        registered-at: uint
    }
)

;; Research/Conference proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        start-block: uint,
        end-block: uint,
        votes-approve: uint,
        votes-reject: uint,
        votes-abstain: uint,
        total-voting-power-used: uint,
        status: uint,
        finalized: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: uint,
        voting-power: uint,
        voted-at: uint
    }
)

;; Delegation map - who delegated to whom
(define-map delegations
    principal
    principal
)

;; Track delegated voting power received
(define-map delegated-power
    principal
    uint
)

;; ============================================
;; Private Functions
;; ============================================

;; Check if caller is the contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if principal is a registered reviewer
(define-private (is-reviewer (who principal))
    (is-some (map-get? reviewers who))
)

;; Get voting power including delegated power
(define-private (get-total-voting-power (who principal))
    (let (
        (base-power (default-to u0 (get voting-power (map-get? reviewers who))))
        (extra-power (default-to u0 (map-get? delegated-power who)))
    )
        (+ base-power extra-power)
    )
)

;; Check if proposal voting is still active
(define-private (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (<= (get start-block proposal) stacks-block-height)
            (< stacks-block-height (get end-block proposal))
            (not (get finalized proposal))
        )
        false
    )
)

;; Check if voting period has ended
(define-private (has-voting-ended (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (>= stacks-block-height (get end-block proposal))
        false
    )
)

;; Get the final delegate (follow delegation chain)
(define-private (get-final-delegate (voter principal))
    (match (map-get? delegations voter)
        delegate delegate
        voter
    )
)

;; ============================================
;; Public Functions - Admin
;; ============================================

;; Register a new reviewer
(define-public (register-reviewer (reviewer principal) (initial-voting-power uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-reviewer reviewer)) ERR-ALREADY-REVIEWER)
        (map-set reviewers reviewer {
            voting-power: initial-voting-power,
            reviews-completed: u0,
            registered-at: stacks-block-height
        })
        (var-set total-reviewers (+ (var-get total-reviewers) u1))
        (ok true)
    )
)

;; Remove a reviewer
(define-public (remove-reviewer (reviewer principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-reviewer reviewer) ERR-NOT-REVIEWER)
        (map-delete reviewers reviewer)
        (var-set total-reviewers (- (var-get total-reviewers) u1))
        (ok true)
    )
)

;; Update reviewer voting power
(define-public (update-voting-power (reviewer principal) (new-power uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? reviewers reviewer)
            existing-reviewer (begin
                (map-set reviewers reviewer (merge existing-reviewer { voting-power: new-power }))
                (ok true)
            )
            ERR-NOT-REVIEWER
        )
    )
)

;; ============================================
;; Public Functions - Proposals
;; ============================================

;; Submit a new research publication proposal
(define-public (submit-publication-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let (
        (proposal-id (+ (var-get proposal-counter) u1))
    )
        (asserts! (is-reviewer tx-sender) ERR-NOT-REVIEWER)
        (asserts! (> (len title) u0) ERR-INVALID-TITLE)
        (asserts! (> (len description) u0) ERR-INVALID-DESCRIPTION)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: PROPOSAL-TYPE-PUBLICATION,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height VOTING-DURATION),
            votes-approve: u0,
            votes-reject: u0,
            votes-abstain: u0,
            total-voting-power-used: u0,
            status: STATUS-ACTIVE,
            finalized: false
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Submit a new conference presentation proposal
(define-public (submit-conference-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let (
        (proposal-id (+ (var-get proposal-counter) u1))
    )
        (asserts! (is-reviewer tx-sender) ERR-NOT-REVIEWER)
        (asserts! (> (len title) u0) ERR-INVALID-TITLE)
        (asserts! (> (len description) u0) ERR-INVALID-DESCRIPTION)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: PROPOSAL-TYPE-CONFERENCE,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height VOTING-DURATION),
            votes-approve: u0,
            votes-reject: u0,
            votes-abstain: u0,
            total-voting-power-used: u0,
            status: STATUS-ACTIVE,
            finalized: false
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; ============================================
;; Public Functions - Voting
;; ============================================

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-option uint))
    (let (
        (voter (get-final-delegate tx-sender))
        (voting-power (get-total-voting-power tx-sender))
    )
        (asserts! (is-reviewer tx-sender) ERR-NOT-REVIEWER)
        (asserts! (is-some (map-get? proposals proposal-id)) ERR-PROPOSAL-NOT-FOUND)
        (asserts! (is-voting-active proposal-id) ERR-VOTING-CLOSED)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            {
                vote: vote-option,
                voting-power: voting-power,
                voted-at: stacks-block-height
            }
        )

        ;; Update proposal vote counts
        (match (map-get? proposals proposal-id)
            proposal (begin
                (map-set proposals proposal-id
                    (merge proposal {
                        votes-approve: (if (is-eq vote-option VOTE-APPROVE)
                            (+ (get votes-approve proposal) voting-power)
                            (get votes-approve proposal)),
                        votes-reject: (if (is-eq vote-option VOTE-REJECT)
                            (+ (get votes-reject proposal) voting-power)
                            (get votes-reject proposal)),
                        votes-abstain: (if (is-eq vote-option VOTE-ABSTAIN)
                            (+ (get votes-abstain proposal) voting-power)
                            (get votes-abstain proposal)),
                        total-voting-power-used: (+ (get total-voting-power-used proposal) voting-power)
                    })
                )
                ;; Update reviewer's completed reviews count
                (match (map-get? reviewers tx-sender)
                    reviewer-data (map-set reviewers tx-sender
                        (merge reviewer-data { reviews-completed: (+ (get reviews-completed reviewer-data) u1) }))
                    true
                )
                (ok true)
            )
            ERR-PROPOSAL-NOT-FOUND
        )
    )
)

;; Finalize a proposal after voting ends
(define-public (finalize-proposal (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (begin
            (asserts! (has-voting-ended proposal-id) ERR-VOTING-NOT-ENDED)
            (asserts! (not (get finalized proposal)) ERR-PROPOSAL-ALREADY-FINALIZED)
            (let (
                (new-status (if (> (get votes-approve proposal) (get votes-reject proposal))
                    STATUS-APPROVED
                    STATUS-REJECTED))
            )
                (map-set proposals proposal-id
                    (merge proposal {
                        status: new-status,
                        finalized: true
                    })
                )
                (ok new-status)
            )
        )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; ============================================
;; Public Functions - Delegation
;; ============================================

;; Delegate voting power to another reviewer
(define-public (delegate-vote (delegate-to principal))
    (begin
        (asserts! (is-reviewer tx-sender) ERR-NOT-REVIEWER)
        (asserts! (is-reviewer delegate-to) ERR-NOT-REVIEWER)
        (asserts! (not (is-eq tx-sender delegate-to)) ERR-SELF-DELEGATION)
        (asserts! (is-none (map-get? delegations tx-sender)) ERR-ALREADY-DELEGATED)
        ;; Prevent circular delegation (check if delegate-to has delegated to tx-sender)
        (asserts! (not (is-eq (default-to delegate-to (map-get? delegations delegate-to)) tx-sender)) ERR-CIRCULAR-DELEGATION)

        (let (
            (delegator-power (default-to u0 (get voting-power (map-get? reviewers tx-sender))))
            (current-delegated (default-to u0 (map-get? delegated-power delegate-to)))
        )
            (map-set delegations tx-sender delegate-to)
            (map-set delegated-power delegate-to (+ current-delegated delegator-power))
            (ok true)
        )
    )
)

;; Revoke delegation
(define-public (revoke-delegation)
    (match (map-get? delegations tx-sender)
        delegate-to (let (
            (delegator-power (default-to u0 (get voting-power (map-get? reviewers tx-sender))))
            (current-delegated (default-to u0 (map-get? delegated-power delegate-to)))
        )
            (map-delete delegations tx-sender)
            (map-set delegated-power delegate-to (- current-delegated delegator-power))
            (ok true)
        )
        ERR-DELEGATION-NOT-FOUND
    )
)

;; ============================================
;; Read-Only Functions
;; ============================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get reviewer details
(define-read-only (get-reviewer (reviewer principal))
    (map-get? reviewers reviewer)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get delegation for a reviewer
(define-read-only (get-delegation (delegator principal))
    (map-get? delegations delegator)
)

;; Get total delegated power received by a reviewer
(define-read-only (get-delegated-power-received (reviewer principal))
    (default-to u0 (map-get? delegated-power reviewer))
)

;; Get total voting power (base + delegated)
(define-read-only (get-reviewer-total-power (reviewer principal))
    (get-total-voting-power reviewer)
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total registered reviewers
(define-read-only (get-total-reviewers)
    (var-get total-reviewers)
)

;; Check if address is a registered reviewer
(define-read-only (check-is-reviewer (who principal))
    (is-reviewer who)
)

;; Check if voting is still active for a proposal
(define-read-only (check-voting-active (proposal-id uint))
    (is-voting-active proposal-id)
)

;; Check if proposal has reached minimum reviewer consensus
(define-read-only (has-reached-consensus (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (>= (get total-voting-power-used proposal) MIN-REVIEWERS-FOR-CONSENSUS)
        false
    )
)

;; Get proposal status as string representation
(define-read-only (get-proposal-status-name (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (if (is-eq (get status proposal) STATUS-ACTIVE)
            "active"
            (if (is-eq (get status proposal) STATUS-APPROVED)
                "approved"
                "rejected"))
        "not-found"
    )
)

;; Get proposal type as string representation
(define-read-only (get-proposal-type-name (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (if (is-eq (get proposal-type proposal) PROPOSAL-TYPE-PUBLICATION)
            "publication"
            "conference")
        "not-found"
    )
)
