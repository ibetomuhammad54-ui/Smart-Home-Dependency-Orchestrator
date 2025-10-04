;; Basic Skill Atrophy Accelerator Smart Contract
;; Makes turning on lights manually feel like advanced electrical engineering
;; This contract progressively increases the complexity of manual device controls
;; while enhancing voice command dependency through gamification and difficulty scaling

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-DIFFICULTY (err u400))
(define-constant ERR-DEVICE-LOCKED (err u403))
(define-constant ERR-SKILL-TOO-LOW (err u402))
(define-constant ERR-INVALID-USER (err u405))
(define-constant ERR-SYSTEM-NOT-INITIALIZED (err u406))

;; Difficulty levels for manual controls
(define-constant DIFFICULTY-EASY u1)
(define-constant DIFFICULTY-MEDIUM u2)
(define-constant DIFFICULTY-HARD u3)
(define-constant DIFFICULTY-EXPERT u4)
(define-constant DIFFICULTY-MASTER u5)
(define-constant DIFFICULTY-IMPOSSIBLE u6)

;; Device types
(define-constant DEVICE-LIGHT u1)
(define-constant DEVICE-THERMOSTAT u2)
(define-constant DEVICE-LOCK u3)
(define-constant DEVICE-APPLIANCE u4)
(define-constant DEVICE-SECURITY u5)

;; Data Variables
(define-data-var system-initialized bool false)
(define-data-var global-difficulty-multiplier uint u100) ;; Percentage multiplier
(define-data-var voice-command-bonus uint u20) ;; Bonus points for voice commands
(define-data-var manual-penalty uint u10) ;; Penalty for manual operations
(define-data-var emergency-override-active bool false)

;; Data Maps
;; User skill degradation tracking
(define-map user-skills
    { user: principal }
    {
        manual-skill-level: uint,
        voice-dependency-level: uint,
        last-manual-use: uint,
        total-voice-commands: uint,
        total-manual-attempts: uint,
        skill-degradation-rate: uint,
        preferred-difficulty: uint
    }
)

;; Device difficulty configuration
(define-map device-difficulty
    { device-id: (string-ascii 50) }
    {
        device-type: uint,
        current-difficulty: uint,
        base-complexity: uint,
        unlock-sequence-length: uint,
        requires-voice-confirmation: bool,
        manual-lock-timeout: uint,
        owner: principal
    }
)

;; User interaction history
(define-map interaction-history
    { user: principal, session-id: uint }
    {
        timestamp: uint,
        device-id: (string-ascii 50),
        interaction-type: (string-ascii 20), ;; "manual" or "voice"
        success: bool,
        difficulty-level: uint,
        time-taken: uint,
        frustration-score: uint
    }
)

;; Skill challenges for manual operations
(define-map active-challenges
    { user: principal, device-id: (string-ascii 50) }
    {
        challenge-type: (string-ascii 30),
        steps-required: (list 10 (string-ascii 100)),
        current-step: uint,
        time-limit: uint,
        started-at: uint,
        attempts-made: uint,
        max-attempts: uint
    }
)

;; Public Functions

;; Initialize the system with default parameters
(define-public (initialize-system)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (not (var-get system-initialized)) (err u409)) ;; Already initialized
        (var-set system-initialized true)
        (var-set global-difficulty-multiplier u100)
        (var-set voice-command-bonus u20)
        (var-set manual-penalty u10)
        (ok true)
    )
)

;; Register a new user with default skill levels
(define-public (register-user)
    (let ((user tx-sender))
        (asserts! (var-get system-initialized) ERR-SYSTEM-NOT-INITIALIZED)
        (asserts! (is-none (map-get? user-skills { user: user })) (err u409)) ;; User already exists
        (map-set user-skills
            { user: user }
            {
                manual-skill-level: u100, ;; Start at 100% skill
                voice-dependency-level: u0, ;; Start with no dependency
                last-manual-use: stacks-block-height,
                total-voice-commands: u0,
                total-manual-attempts: u0,
                skill-degradation-rate: u5, ;; 5% degradation rate
                preferred-difficulty: DIFFICULTY-EASY
            }
        )
        (ok true)
    )
)

;; Register a new device with initial difficulty settings
(define-public (register-device (device-id (string-ascii 50)) (device-type uint) (base-complexity uint))
    (begin
        (asserts! (var-get system-initialized) ERR-SYSTEM-NOT-INITIALIZED)
        (asserts! (<= device-type DEVICE-SECURITY) ERR-INVALID-DIFFICULTY)
        (asserts! (<= base-complexity DIFFICULTY-IMPOSSIBLE) ERR-INVALID-DIFFICULTY)
        (asserts! (is-none (map-get? device-difficulty { device-id: device-id })) (err u409))
        (map-set device-difficulty
            { device-id: device-id }
            {
                device-type: device-type,
                current-difficulty: DIFFICULTY-EASY,
                base-complexity: base-complexity,
                unlock-sequence-length: u3, ;; Start with 3-step sequence
                requires-voice-confirmation: false,
                manual-lock-timeout: u1000, ;; 1000 blocks timeout
                owner: tx-sender
            }
        )
        (ok true)
    )
)

;; Adjust difficulty level for a specific device
(define-public (adjust-difficulty (device-id (string-ascii 50)) (new-difficulty uint))
    (let ((device (unwrap! (map-get? device-difficulty { device-id: device-id }) ERR-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get owner device)) ERR-UNAUTHORIZED)
        (asserts! (<= new-difficulty DIFFICULTY-IMPOSSIBLE) ERR-INVALID-DIFFICULTY)
        (asserts! (>= new-difficulty DIFFICULTY-EASY) ERR-INVALID-DIFFICULTY)
        (map-set device-difficulty
            { device-id: device-id }
            (merge device { current-difficulty: new-difficulty })
        )
        (ok true)
    )
)

;; Process a voice command interaction
(define-public (process-voice-command (device-id (string-ascii 50)) (session-id uint))
    (let (
        (user tx-sender)
        (current-time stacks-block-height)
        (user-data (unwrap! (map-get? user-skills { user: user }) ERR-INVALID-USER))
        (device (unwrap! (map-get? device-difficulty { device-id: device-id }) ERR-NOT-FOUND))
    )
        (asserts! (var-get system-initialized) ERR-SYSTEM-NOT-INITIALIZED)
        ;; Update user stats for voice command usage
        (map-set user-skills
            { user: user }
            (merge user-data {
                total-voice-commands: (+ (get total-voice-commands user-data) u1),
                voice-dependency-level: (min u100 (+ (get voice-dependency-level user-data) u2))
            })
        )
        ;; Record interaction
        (map-set interaction-history
            { user: user, session-id: session-id }
            {
                timestamp: current-time,
                device-id: device-id,
                interaction-type: "voice",
                success: true,
                difficulty-level: u0, ;; Voice commands are easy
                time-taken: u5, ;; Quick voice command
                frustration-score: u0
            }
        )
        (ok true)
    )
)

;; Attempt manual device control (with progressive difficulty)
(define-public (attempt-manual-control (device-id (string-ascii 50)) (session-id uint) (sequence-input (list 10 (string-ascii 50))))
    (let (
        (user tx-sender)
        (current-time stacks-block-height)
        (user-data (unwrap! (map-get? user-skills { user: user }) ERR-INVALID-USER))
        (device (unwrap! (map-get? device-difficulty { device-id: device-id }) ERR-NOT-FOUND))
        (skill-level (get manual-skill-level user-data))
        (device-difficulty (get current-difficulty device))
        (required-skill (* device-difficulty u15)) ;; Each difficulty level requires 15% more skill
    )
        (asserts! (var-get system-initialized) ERR-SYSTEM-NOT-INITIALIZED)
        (asserts! (not (var-get emergency-override-active)) ERR-DEVICE-LOCKED)
        ;; Check if user has sufficient skill for this difficulty
        (asserts! (>= skill-level required-skill) ERR-SKILL-TOO-LOW)
        
        ;; Simulate the complexity of manual operation
        (let (
            (success (>= skill-level (+ required-skill (* device-difficulty u5))))
            (time-taken (* device-difficulty u10)) ;; More difficult = more time
            (frustration-score (if success u0 (* device-difficulty u15)))
        )
            ;; Degrade manual skill slightly with each use
            (map-set user-skills
                { user: user }
                (merge user-data {
                    manual-skill-level: (if (> skill-level u10) (- skill-level (get skill-degradation-rate user-data)) skill-level),
                    last-manual-use: current-time,
                    total-manual-attempts: (+ (get total-manual-attempts user-data) u1)
                })
            )
            
            ;; Record interaction
            (map-set interaction-history
                { user: user, session-id: session-id }
                {
                    timestamp: current-time,
                    device-id: device-id,
                    interaction-type: "manual",
                    success: success,
                    difficulty-level: device-difficulty,
                    time-taken: time-taken,
                    frustration-score: frustration-score
                }
            )
            
            (if success
                (ok { success: true, message: "Manual control successful, but consider voice commands for easier operation" })
                (err u422) ;; Operation failed due to complexity
            )
        )
    )
)

;; Create a skill challenge for advanced manual operations
(define-public (create-skill-challenge (device-id (string-ascii 50)) (challenge-type (string-ascii 30)))
    (let (
        (user tx-sender)
        (device (unwrap! (map-get? device-difficulty { device-id: device-id }) ERR-NOT-FOUND))
        (difficulty (get current-difficulty device))
        (steps (list "verify-identity" "input-sequence" "confirm-action" "override-safety" "complete-unlock"))
    )
        (asserts! (var-get system-initialized) ERR-SYSTEM-NOT-INITIALIZED)
        (asserts! (is-eq user (get owner device)) ERR-UNAUTHORIZED)
        
        (map-set active-challenges
            { user: user, device-id: device-id }
            {
                challenge-type: challenge-type,
                steps-required: steps,
                current-step: u0,
                time-limit: (* difficulty u100), ;; More difficulty = more time pressure
                started-at: stacks-block-height,
                attempts-made: u0,
                max-attempts: (if (> difficulty u3) u2 u5) ;; Harder challenges have fewer attempts
            }
        )
        (ok true)
    )
)

;; Emergency override to restore easy manual controls
(define-public (emergency-override (emergency-code (string-ascii 20)))
    (begin
        (asserts! (is-eq emergency-code "RESTORE-MANUAL-CONTROL") ERR-UNAUTHORIZED)
        (var-set emergency-override-active true)
        (var-set global-difficulty-multiplier u50) ;; Reduce all difficulty by 50%
        (ok { message: "Emergency override activated - manual controls restored to easier settings" })
    )
)

;; Private helper functions
(define-private (min (a uint) (b uint))
    (if (<= a b) a b)
)

(define-private (max (a uint) (b uint))
    (if (>= a b) a b)
)

;; Read-Only Functions

;; Get user's current skill levels and stats
(define-read-only (get-user-skills (user principal))
    (map-get? user-skills { user: user })
)

;; Get device difficulty configuration
(define-read-only (get-device-difficulty (device-id (string-ascii 50)))
    (map-get? device-difficulty { device-id: device-id })
)

;; Calculate required skill level for a device
(define-read-only (calculate-required-skill (device-id (string-ascii 50)))
    (match (map-get? device-difficulty { device-id: device-id })
        device-data (* (get current-difficulty device-data) u15)
        u0
    )
)

;; Check if user can operate device manually
(define-read-only (can-operate-manually (user principal) (device-id (string-ascii 50)))
    (match (map-get? user-skills { user: user })
        user-data (
            match (map-get? device-difficulty { device-id: device-id })
                device-data (
                    let ((required-skill (* (get current-difficulty device-data) u15)))
                        (>= (get manual-skill-level user-data) required-skill)
                )
                false
        )
        false
    )
)

;; Get interaction history for analysis
(define-read-only (get-interaction-history (user principal) (session-id uint))
    (map-get? interaction-history { user: user, session-id: session-id })
)

;; Get system status
(define-read-only (get-system-status)
    {
        initialized: (var-get system-initialized),
        emergency-override: (var-get emergency-override-active),
        difficulty-multiplier: (var-get global-difficulty-multiplier),
        voice-bonus: (var-get voice-command-bonus),
        manual-penalty: (var-get manual-penalty)
    }
)