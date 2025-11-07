;; Crypto Quest
;; A blockchain-based quest with progressive puzzles and rewards

;; Constants
(define-constant error-unauthorized (err u1))
(define-constant error-game-inactive (err u2))
(define-constant error-invalid-level (err u3))
(define-constant error-level-finished (err u4))
(define-constant error-incorrect-solution (err u5))
(define-constant error-not-available (err u6))
(define-constant error-insufficient-funds (err u7))

;; Data Variables
(define-data-var protocol-admin principal tx-sender)
(define-data-var game-active bool false)
(define-data-var current-phase uint u0)
(define-data-var participation-fee uint u1000000) ;; 1 STX
(define-data-var total-rewards uint u0)

;; Quest Level Structure
(define-map quest-levels
   uint
   {
       level-clue: (string-utf8 256),
       answer-hash: (buff 32), ;; SHA256 hash of the solution
       available-at-height: uint,
       completion-reward: uint,
       level-completed: bool
   }
)

;; Explorer Progress Tracking
(define-map explorer-advancement
   principal
   {
       current-level: uint,
       finished-levels: (list 20 uint),
       last-attempt-height: uint,
       levels-completed: uint
   }
)

;; Explorer Solutions History
(define-map attempt-history
   {level-id: uint, player-principal: principal}
   {
       attempt-count: uint,
       completed-at-height: (optional uint)
   }
)

;; Events
(define-map level-winners
   uint
   (list 10 {player-principal: principal, completion-height: uint})
)

;; Authorization
(define-private (is-administrator)
   (is-eq tx-sender (var-get protocol-admin)))

;; Quest Management Functions
(define-public (start-game)
   (begin
       (asserts! (is-administrator) error-unauthorized)
       (var-set game-active true)
       (var-set current-phase u0)
       (var-set total-rewards u0)
       (ok true)))

(define-public (create-level
   (level-id uint)
   (level-clue (string-utf8 256))
   (answer-hash (buff 32))
   (unlock-height uint)
   (level-reward uint))
   (begin
       (asserts! (is-administrator) error-unauthorized)
       (map-set quest-levels level-id
           {
               level-clue: level-clue,
               answer-hash: answer-hash,
               available-at-height: unlock-height,
               completion-reward: level-reward,
               level-completed: false
           })
       (var-set total-rewards (+ (var-get total-rewards) level-reward))
       (ok true)))

;; Explorer Registration
(define-public (join-game)
   (begin
       (asserts! (var-get game-active) error-game-inactive)
       ;; Require participation fee
       (try! (stx-transfer? (var-get participation-fee) tx-sender (var-get protocol-admin)))
       
       (map-set explorer-advancement tx-sender
           {
               current-level: u0,
               finished-levels: (list),
               last-attempt-height: u0,
               levels-completed: u0
           })
       (ok true)))

;; Gameplay Functions
(define-public (try-solution
   (level-id uint)
   (player-answer (buff 32)))
   (let (
       (level-info (unwrap! (map-get? quest-levels level-id) error-invalid-level))
       (player-info (unwrap! (map-get? explorer-advancement tx-sender) error-invalid-level))
       )
       ;; Check level availability
       (asserts! (var-get game-active) error-game-inactive)
       (asserts! (>= block-height (get available-at-height level-info)) error-not-available)
       (asserts! (not (get level-completed level-info)) error-level-finished)
       
       ;; Verify solution - directly compare the hashes
       (if (is-eq player-answer (get answer-hash level-info))
           (begin
               ;; Update level status
               (map-set quest-levels level-id
                   (merge level-info {level-completed: true}))
               
               ;; Update explorer progress
               (map-set explorer-advancement tx-sender
                   (merge player-info {
                       current-level: (+ level-id u1),
                       finished-levels: (unwrap! (as-max-len? 
                           (append (get finished-levels player-info) level-id) u20)
                           error-invalid-level),
                       levels-completed: (+ (get levels-completed player-info) u1)
                   }))
               
               ;; Record solution
               (map-set attempt-history
                   {level-id: level-id, player-principal: tx-sender}
                   {
                       attempt-count: u1,
                       completed-at-height: (some block-height)
                   })
               
               ;; Award reward
               (try! (stx-transfer? (get completion-reward level-info) (var-get protocol-admin) tx-sender))
               
               ;; Record champion
               (match (map-get? level-winners level-id)
                   winners-list (map-set level-winners level-id
                       (unwrap! (as-max-len?
                           (append winners-list {player-principal: tx-sender, completion-height: block-height})
                           u10)
                           error-invalid-level))
                   (map-set level-winners level-id
                       (list {player-principal: tx-sender, completion-height: block-height})))
               
               (ok true))
           error-incorrect-solution)))

;; Read-only functions
(define-read-only (view-level-clue (level-id uint))
   (match (map-get? quest-levels level-id)
       level-info (if (>= block-height (get available-at-height level-info))
           (ok (get level-clue level-info))
           error-not-available)
       error-invalid-level))

(define-read-only (view-player-progress (player-principal principal))
   (map-get? explorer-advancement player-principal))

(define-read-only (view-level-winners (level-id uint))
   (map-get? level-winners level-id))

(define-read-only (view-game-status)
   {
       active: (var-get game-active),
       current-level: (var-get current-phase),
       total-prize-pool: (var-get total-rewards),
       entry-fee: (var-get participation-fee)
   })