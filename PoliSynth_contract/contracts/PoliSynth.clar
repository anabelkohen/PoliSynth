;; title: PoliSynth
;; version: 1.0.0
;; summary: Synthetic regulatory exposure protocol tokenizing government policy impact
;; description: This protocol allows users to gain exposure to government policy changes
;;              through synthetic tokens backed by oracle feeds tracking legislative changes
;;              and compliance environment shifts.

;; traits
;;

;; token definitions
;; SIP-010 compliant fungible token for synthetic policy exposure
(define-fungible-token polisynth-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-oracle (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-policy-not-found (err u105))
(define-constant err-oracle-not-found (err u106))
(define-constant err-stale-data (err u107))
(define-constant err-position-not-found (err u108))
(define-constant err-invalid-multiplier (err u109))

;; Maximum staleness for oracle data (in blocks)
(define-constant max-data-staleness u144) ;; ~24 hours at 10 min/block

;; data vars
;;
(define-data-var policy-counter uint u0)
(define-data-var oracle-counter uint u0)
(define-data-var total-supply uint u0)
(define-data-var protocol-paused bool false)

;; data maps
;;

;; Oracle registry - tracks authorized oracles providing legislative data
(define-map oracles
    principal
    {
        authorized: bool,
        reputation: uint,
        last-update: uint
    }
)

;; Policy registry - tracks different policy areas being monitored
(define-map policies
    uint ;; policy-id
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        oracle: principal,
        impact-score: uint, ;; 0-1000 representing policy impact
        last-updated: uint,
        active: bool
    }
)

;; Oracle data feeds - stores latest legislative data
(define-map oracle-feeds
    { oracle: principal, policy-id: uint }
    {
        legislative-index: uint, ;; Composite score of legislative activity
        compliance-burden: uint, ;; 0-1000 compliance cost index
        timestamp: uint,
        block-height: uint
    }
)

;; User positions - tracks synthetic exposure positions
(define-map positions
    { user: principal, policy-id: uint }
    {
        synthetic-balance: uint,
        entry-index: uint,
        entry-block: uint,
        multiplier: uint ;; 1-10x leverage
    }
)

;; Position IDs for enumeration
(define-map user-position-count
    principal
    uint
)

;; public functions
;;

;; Oracle Management

;; Register a new oracle
(define-public (register-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set oracles oracle {
            authorized: true,
            reputation: u100,
            last-update: stacks-block-height
        }))
    )
)

;; Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set oracles oracle {
            authorized: false,
            reputation: u0,
            last-update: stacks-block-height
        }))
    )
)

;; Policy Management

;; Create a new policy tracking area
(define-public (create-policy (name (string-ascii 64)) (description (string-ascii 256)) (oracle principal))
    (let
        (
            (new-policy-id (+ (var-get policy-counter) u1))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-oracle-authorized oracle) err-invalid-oracle)
        (var-set policy-counter new-policy-id)
        (ok (map-set policies new-policy-id {
            name: name,
            description: description,
            oracle: oracle,
            impact-score: u500, ;; Start at neutral 500/1000
            last-updated: stacks-block-height,
            active: true
        }))
    )
)

;; Deactivate a policy
(define-public (deactivate-policy (policy-id uint))
    (let
        (
            (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set policies policy-id (merge policy { active: false })))
    )
)

;; Oracle Data Feed Updates

;; Submit oracle data update for a policy
(define-public (submit-oracle-data
    (policy-id uint)
    (legislative-index uint)
    (compliance-burden uint))
    (let
        (
            (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
            (oracle-data (unwrap! (map-get? oracles tx-sender) err-not-authorized))
        )
        (asserts! (get authorized oracle-data) err-not-authorized)
        (asserts! (is-eq tx-sender (get oracle policy)) err-not-authorized)
        (asserts! (get active policy) err-policy-not-found)

        ;; Update oracle feed
        (map-set oracle-feeds
            { oracle: tx-sender, policy-id: policy-id }
            {
                legislative-index: legislative-index,
                compliance-burden: compliance-burden,
                timestamp: stacks-block-height,
                block-height: stacks-block-height
            }
        )

        ;; Update policy impact score based on oracle data
        (map-set policies policy-id
            (merge policy {
                impact-score: (calculate-impact-score legislative-index compliance-burden),
                last-updated: stacks-block-height
            })
        )

        ;; Update oracle reputation
        (map-set oracles tx-sender
            (merge oracle-data { last-update: stacks-block-height })
        )

        (ok true)
    )
)

;; Position Management

;; Open a synthetic position on a policy
(define-public (open-position
    (policy-id uint)
    (amount uint)
    (multiplier uint))
    (let
        (
            (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
            (feed-data (unwrap! (get-latest-feed-data policy-id) err-oracle-not-found))
        )
        (asserts! (not (var-get protocol-paused)) err-not-authorized)
        (asserts! (get active policy) err-policy-not-found)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (and (>= multiplier u1) (<= multiplier u10)) err-invalid-multiplier)

        ;; Verify data freshness
        (asserts! (is-data-fresh (get block-height feed-data)) err-stale-data)

        ;; Calculate synthetic tokens based on amount and multiplier
        (let
            (
                (synthetic-amount (* amount multiplier))
            )
            ;; Mint synthetic tokens
            (try! (ft-mint? polisynth-token synthetic-amount tx-sender))
            (var-set total-supply (+ (var-get total-supply) synthetic-amount))

            ;; Record position
            (map-set positions
                { user: tx-sender, policy-id: policy-id }
                {
                    synthetic-balance: synthetic-amount,
                    entry-index: (get legislative-index feed-data),
                    entry-block: stacks-block-height,
                    multiplier: multiplier
                }
            )

            ;; Update user position count
            (map-set user-position-count tx-sender
                (+ (default-to u0 (map-get? user-position-count tx-sender)) u1))

            (ok synthetic-amount)
        )
    )
)

;; Close a position and settle
(define-public (close-position (policy-id uint))
    (let
        (
            (position (unwrap! (map-get? positions { user: tx-sender, policy-id: policy-id }) err-position-not-found))
            (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
            (feed-data (unwrap! (get-latest-feed-data policy-id) err-oracle-not-found))
        )
        (asserts! (not (var-get protocol-paused)) err-not-authorized)

        ;; Verify data freshness
        (asserts! (is-data-fresh (get block-height feed-data)) err-stale-data)

        (let
            (
                (synthetic-balance (get synthetic-balance position))
                (pnl (calculate-pnl
                    (get entry-index position)
                    (get legislative-index feed-data)
                    (get multiplier position)))
            )
            ;; Burn synthetic tokens
            (try! (ft-burn? polisynth-token synthetic-balance tx-sender))
            (var-set total-supply (- (var-get total-supply) synthetic-balance))

            ;; Remove position
            (map-delete positions { user: tx-sender, policy-id: policy-id })

            (ok pnl)
        )
    )
)

;; Transfer synthetic tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-authorized)
        (try! (ft-transfer? polisynth-token amount sender recipient))
        (ok true)
    )
)

;; Admin Functions

;; Pause protocol in emergency
(define-public (pause-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-paused true)
        (ok true)
    )
)

;; Resume protocol
(define-public (resume-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-paused false)
        (ok true)
    )
)

;; read only functions
;;

;; Get policy details
(define-read-only (get-policy (policy-id uint))
    (map-get? policies policy-id)
)

;; Get oracle info
(define-read-only (get-oracle-info (oracle principal))
    (map-get? oracles oracle)
)

;; Get latest oracle feed data
(define-read-only (get-feed-data (oracle principal) (policy-id uint))
    (map-get? oracle-feeds { oracle: oracle, policy-id: policy-id })
)

;; Get user position
(define-read-only (get-position (user principal) (policy-id uint))
    (map-get? positions { user: user, policy-id: policy-id })
)

;; Get user's total positions
(define-read-only (get-user-position-count (user principal))
    (default-to u0 (map-get? user-position-count user))
)

;; Get token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance polisynth-token account))
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (var-get total-supply))
)

;; Get protocol status
(define-read-only (is-paused)
    (var-get protocol-paused)
)

;; Get policy counter
(define-read-only (get-policy-count)
    (var-get policy-counter)
)

;; Calculate position PnL
(define-read-only (get-position-pnl (user principal) (policy-id uint))
    (let
        (
            (position (unwrap! (map-get? positions { user: user, policy-id: policy-id }) err-position-not-found))
            (feed-data (unwrap! (get-latest-feed-data policy-id) err-oracle-not-found))
        )
        (ok (calculate-pnl
            (get entry-index position)
            (get legislative-index feed-data)
            (get multiplier position)))
    )
)

;; private functions
;;

;; Check if oracle is authorized
(define-private (is-oracle-authorized (oracle principal))
    (match (map-get? oracles oracle)
        oracle-data (get authorized oracle-data)
        false
    )
)

;; Check if data is fresh (not stale)
(define-private (is-data-fresh (data-block-height uint))
    (<= (- stacks-block-height data-block-height) max-data-staleness)
)

;; Get latest feed data for a policy
(define-private (get-latest-feed-data (policy-id uint))
    (match (map-get? policies policy-id)
        policy (map-get? oracle-feeds { oracle: (get oracle policy), policy-id: policy-id })
        none
    )
)

;; Calculate impact score from oracle data
(define-private (calculate-impact-score (legislative-index uint) (compliance-burden uint))
    ;; Weighted average: 60% legislative activity, 40% compliance burden
    (/ (+ (* legislative-index u60) (* compliance-burden u40)) u100)
)

;; Calculate profit/loss for a position
(define-private (calculate-pnl (entry-index uint) (current-index uint) (multiplier uint))
    (let
        (
            (index-change (if (> current-index entry-index)
                (- current-index entry-index)
                u0))
        )
        ;; PnL is the change in index multiplied by the leverage
        (* index-change multiplier)
    )
)
