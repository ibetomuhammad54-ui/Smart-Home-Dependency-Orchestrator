;; Connectivity Crisis Simulation Engine Smart Contract
;; Randomly disconnects devices to test your survival instincts
;; This contract manages controlled network disruption protocols to build user resilience
;; and test emergency response capabilities in IoT environments

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-PARAMETERS (err u400))
(define-constant ERR-SIMULATION-ACTIVE (err u409))
(define-constant ERR-DEVICE-OFFLINE (err u503))
(define-constant ERR-EMERGENCY-MODE (err u500))
(define-constant ERR-INSUFFICIENT-RESILIENCE (err u402))
(define-constant ERR-COOLDOWN-ACTIVE (err u425))

;; Crisis simulation types
(define-constant CRISIS-RANDOM-DISCONNECT u1)
(define-constant CRISIS-NETWORK-PARTITION u2)
(define-constant CRISIS-CASCADING-FAILURE u3)
(define-constant CRISIS-POWER-SURGE u4)
(define-constant CRISIS-SECURITY-BREACH u5)
(define-constant CRISIS-SYSTEM-OVERLOAD u6)

;; Severity levels
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)
(define-constant SEVERITY-CATASTROPHIC u5)

;; Device connectivity states
(define-constant STATUS-ONLINE u1)
(define-constant STATUS-OFFLINE u2)
(define-constant STATUS-UNSTABLE u3)
(define-constant STATUS-RECOVERING u4)
(define-constant STATUS-EMERGENCY u5)

;; Data Variables
(define-data-var system-active bool false)
(define-data-var emergency-mode bool false)
(define-data-var global-resilience-multiplier uint u100)
(define-data-var simulation-frequency uint u1440) ;; blocks between simulations (approximately 10 days)
(define-data-var last-global-crisis uint u0)
(define-data-var crisis-counter uint u0)
(define-data-var total-devices-monitored uint u0)

;; Data Maps
;; Device network status and monitoring
(define-map device-connectivity
    { device-id: (string-ascii 50) }
    {
        current-status: uint,
        last-online: uint,
        disconnection-count: uint,
        recovery-time: uint,
        stability-score: uint,
        owner: principal,
        critical-device: bool,
        backup-available: bool
    }
)

;; Active crisis simulations
(define-map active-simulations
    { simulation-id: uint }
    {
        crisis-type: uint,
        severity: uint,
        affected-devices: (list 20 (string-ascii 50)),
        started-at: uint,
        duration: uint,
        recovery-deadline: uint,
        success-criteria: (string-ascii 100),
        creator: principal
    }
)

;; User resilience profiles
(define-map user-resilience
    { user: principal }
    {
        resilience-score: uint,
        successful-recoveries: uint,
        failed-recoveries: uint,
        average-recovery-time: uint,
        emergency-responses: uint,
        survival-instinct-level: uint,
        panic-threshold: uint,
        last-crisis-response: uint
    }
)

;; Crisis response logs
(define-map crisis-responses
    { user: principal, crisis-id: uint }
    {
        response-time: uint,
        actions-taken: (list 10 (string-ascii 50)),
        devices-restored: uint,
        manual-overrides-used: uint,
        panic-level: uint,
        recovery-success: bool,
        lessons-learned: (string-ascii 200)
    }
)

;; Network disruption patterns
(define-map disruption-patterns
    { pattern-id: uint }
    {
        pattern-name: (string-ascii 50),
        trigger-conditions: (list 5 (string-ascii 100)),
        affected-device-types: (list 10 uint),
        escalation-rules: (string-ascii 200),
        recovery-procedure: (string-ascii 300),
        difficulty-rating: uint
    }
)

;; Emergency protocol activation
(define-map emergency-protocols
    { protocol-id: uint }
    {
        protocol-name: (string-ascii 50),
        activation-threshold: uint,
        automated-actions: (list 15 (string-ascii 100)),
        manual-steps-required: (list 10 (string-ascii 150)),
        timeout-duration: uint,
        success-rate: uint
    }
)

;; Public Functions

;; Initialize the crisis simulation system
(define-public (initialize-system (initial-frequency uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (not (var-get system-active)) (err u409))
        (asserts! (> initial-frequency u100) ERR-INVALID-PARAMETERS)
        (var-set system-active true)
        (var-set simulation-frequency initial-frequency)
        (var-set global-resilience-multiplier u100)
        (var-set last-global-crisis stacks-block-height)
        (ok true)
    )
)

;; Register a device for connectivity monitoring
(define-public (register-device (device-id (string-ascii 50)) (is-critical bool) (has-backup bool))
    (begin
        (asserts! (var-get system-active) ERR-NOT-FOUND)
        (asserts! (is-none (map-get? device-connectivity { device-id: device-id })) (err u409))
        (map-set device-connectivity
            { device-id: device-id }
            {
                current-status: STATUS-ONLINE,
                last-online: stacks-block-height,
                disconnection-count: u0,
                recovery-time: u0,
                stability-score: u100,
                owner: tx-sender,
                critical-device: is-critical,
                backup-available: has-backup
            }
        )
        (var-set total-devices-monitored (+ (var-get total-devices-monitored) u1))
        (ok true)
    )
)

;; Register user for resilience tracking
(define-public (register-user-profile)
    (let ((user tx-sender))
        (asserts! (var-get system-active) ERR-NOT-FOUND)
        (asserts! (is-none (map-get? user-resilience { user: user })) (err u409))
        (map-set user-resilience
            { user: user }
            {
                resilience-score: u50, ;; Start at moderate resilience
                successful-recoveries: u0,
                failed-recoveries: u0,
                average-recovery-time: u0,
                emergency-responses: u0,
                survival-instinct-level: u30,
                panic-threshold: u70,
                last-crisis-response: u0
            }
        )
        (ok true)
    )
)

;; Start a controlled connectivity crisis simulation
(define-public (start-simulation (crisis-type uint) (severity uint) (target-devices (list 20 (string-ascii 50))) (duration uint))
    (let (
        (simulation-id (+ (var-get crisis-counter) u1))
        (recovery-time (* duration (+ u1 severity))) ;; More severe = longer recovery
    )
        (asserts! (var-get system-active) ERR-NOT-FOUND)
        (asserts! (not (var-get emergency-mode)) ERR-EMERGENCY-MODE)
        (asserts! (<= crisis-type CRISIS-SYSTEM-OVERLOAD) ERR-INVALID-PARAMETERS)
        (asserts! (<= severity SEVERITY-CATASTROPHIC) ERR-INVALID-PARAMETERS)
        (asserts! (> duration u10) ERR-INVALID-PARAMETERS)
        
        ;; Check cooldown period since last crisis
        (asserts! (>= (- stacks-block-height (var-get last-global-crisis)) (var-get simulation-frequency)) ERR-COOLDOWN-ACTIVE)
        
        ;; Create simulation record
        (map-set active-simulations
            { simulation-id: simulation-id }
            {
                crisis-type: crisis-type,
                severity: severity,
                affected-devices: target-devices,
                started-at: stacks-block-height,
                duration: duration,
                recovery-deadline: (+ stacks-block-height recovery-time),
                success-criteria: "Restore all affected devices within deadline",
                creator: tx-sender
            }
        )
        
        ;; Update affected devices status
        (begin
            (apply-device-disruptions target-devices severity)
            (var-set crisis-counter simulation-id)
            (var-set last-global-crisis stacks-block-height)
            (ok { simulation-id: simulation-id, message: "Crisis simulation initiated - test your survival instincts!" })
        )
    )
)

;; Respond to an active crisis (user recovery attempt)
(define-public (respond-to-crisis (simulation-id uint) (recovery-actions (list 10 (string-ascii 50))))
    (let (
        (user tx-sender)
        (simulation (unwrap! (map-get? active-simulations { simulation-id: simulation-id }) ERR-NOT-FOUND))
        (user-profile (unwrap! (map-get? user-resilience { user: user }) ERR-NOT-FOUND))
        (response-time (- stacks-block-height (get started-at simulation)))
        (is-within-deadline (<= stacks-block-height (get recovery-deadline simulation)))
    )
        (asserts! (var-get system-active) ERR-NOT-FOUND)
        
        ;; Calculate panic level based on response time and user profile
        (let (
            (panic-level (calculate-panic-level response-time (get panic-threshold user-profile) (get severity simulation)))
            (recovery-efficiency (if is-within-deadline u80 u30))
        )
            ;; Record crisis response
            (map-set crisis-responses
                { user: user, crisis-id: simulation-id }
                {
                    response-time: response-time,
                    actions-taken: recovery-actions,
                    devices-restored: (len (get affected-devices simulation)),
                    manual-overrides-used: (if (> panic-level u50) u3 u1),
                    panic-level: panic-level,
                    recovery-success: is-within-deadline,
                    lessons-learned: "Crisis response training improves survival instincts"
                }
            )
            
            ;; Update user resilience profile
            (map-set user-resilience
                { user: user }
                (merge user-profile {
                    resilience-score: (if is-within-deadline 
                                        (min u100 (+ (get resilience-score user-profile) u5))
                                        (max u10 (- (get resilience-score user-profile) u3))),
                    successful-recoveries: (if is-within-deadline (+ (get successful-recoveries user-profile) u1) (get successful-recoveries user-profile)),
                    failed-recoveries: (if is-within-deadline (get failed-recoveries user-profile) (+ (get failed-recoveries user-profile) u1)),
                    survival-instinct-level: (min u100 (+ (get survival-instinct-level user-profile) (if is-within-deadline u8 u3))),
                    last-crisis-response: stacks-block-height
                })
            )
            
            (if is-within-deadline
                (ok { success: true, resilience-gained: u5, message: "Crisis resolved successfully - survival instincts strengthened!" })
                (ok { success: false, resilience-lost: u3, message: "Crisis response too slow - practice emergency procedures" })
            )
        )
    )
)

;; Trigger emergency restoration (panic button)
(define-public (emergency-restore (emergency-code (string-ascii 30)))
    (let ((user tx-sender))
        (asserts! (is-eq emergency-code "EMERGENCY-RESTORE-ALL-DEVICES") ERR-UNAUTHORIZED)
        (asserts! (var-get system-active) ERR-NOT-FOUND)
        
        ;; Activate emergency mode
        (var-set emergency-mode true)
        
        ;; Record emergency response
        (match (map-get? user-resilience { user: user })
            user-data (
                map-set user-resilience
                    { user: user }
                    (merge user-data {
                        emergency-responses: (+ (get emergency-responses user-data) u1),
                        survival-instinct-level: (max u10 (- (get survival-instinct-level user-data) u15)) ;; Penalty for using panic button
                    })
            )
            "No user profile found"
        )
        
        (ok { message: "Emergency restoration activated - all devices being restored" })
    )
)

;; Create a custom disruption pattern
(define-public (create-disruption-pattern (pattern-name (string-ascii 50)) (difficulty uint) (triggers (list 5 (string-ascii 100))))
    (let ((pattern-id (+ (var-get crisis-counter) u100)))
        (asserts! (var-get system-active) ERR-NOT-FOUND)
        (asserts! (<= difficulty u10) ERR-INVALID-PARAMETERS)
        
        (map-set disruption-patterns
            { pattern-id: pattern-id }
            {
                pattern-name: pattern-name,
                trigger-conditions: triggers,
                affected-device-types: (list u1 u2 u3 u4 u5),
                escalation-rules: "Progressive failure cascade based on device dependencies",
                recovery-procedure: "Manual intervention required for each affected subsystem",
                difficulty-rating: difficulty
            }
        )
        (ok pattern-id)
    )
)

;; Simulate device recovery after crisis
(define-public (simulate-recovery (device-id (string-ascii 50)) (recovery-method (string-ascii 50)))
    (let (
        (device (unwrap! (map-get? device-connectivity { device-id: device-id }) ERR-NOT-FOUND))
        (recovery-time (- stacks-block-height (get last-online device)))
    )
        (asserts! (var-get system-active) ERR-NOT-FOUND)
        (asserts! (is-eq tx-sender (get owner device)) ERR-UNAUTHORIZED)
        (asserts! (not (is-eq (get current-status device) STATUS-ONLINE)) ERR-INVALID-PARAMETERS)
        
        (map-set device-connectivity
            { device-id: device-id }
            (merge device {
                current-status: STATUS-ONLINE,
                last-online: stacks-block-height,
                recovery-time: recovery-time,
                stability-score: (if (< recovery-time u50) 
                                   (min u100 (+ (get stability-score device) u5))
                                   (max u20 (- (get stability-score device) u10)))
            })
        )
        (ok { device-id: device-id, recovery-time: recovery-time, new-stability: (get stability-score device) })
    )
)

;; Read-Only Functions

;; Get device connectivity status
(define-read-only (get-device-status (device-id (string-ascii 50)))
    (map-get? device-connectivity { device-id: device-id })
)

;; Get user resilience profile
(define-read-only (get-user-resilience (user principal))
    (map-get? user-resilience { user: user })
)

;; Get active simulation details
(define-read-only (get-simulation-status (simulation-id uint))
    (map-get? active-simulations { simulation-id: simulation-id })
)

;; Calculate user's survival instinct readiness
(define-read-only (calculate-survival-readiness (user principal))
    (match (map-get? user-resilience { user: user })
        user-data (
            let (
                (base-score (get resilience-score user-data))
                (instinct-bonus (/ (get survival-instinct-level user-data) u5))
                (experience-bonus (/ (get successful-recoveries user-data) u2))
                (panic-penalty (/ (- u100 (get panic-threshold user-data)) u10))
            )
                (min u100 (+ base-score instinct-bonus experience-bonus panic-penalty))
        )
        u0
    )
)

;; Get system operational status
(define-read-only (get-system-status)
    {
        active: (var-get system-active),
        emergency-mode: (var-get emergency-mode),
        total-devices: (var-get total-devices-monitored),
        crisis-frequency: (var-get simulation-frequency),
        last-crisis: (var-get last-global-crisis),
        total-simulations: (var-get crisis-counter)
    }
)

;; Private Functions

;; Helper functions for min/max operations
(define-private (min (a uint) (b uint))
    (if (<= a b) a b)
)

(define-private (max (a uint) (b uint))
    (if (>= a b) a b)
)

;; Apply disruptions to multiple devices
(define-private (apply-device-disruptions (devices (list 20 (string-ascii 50))) (severity uint))
    (begin
        (map update-device-status devices)
        true
    )
)

;; Update individual device status during crisis
(define-private (update-device-status (device-id (string-ascii 50)))
    (match (map-get? device-connectivity { device-id: device-id })
        device (
            map-set device-connectivity
                { device-id: device-id }
                (merge device {
                    current-status: STATUS-OFFLINE,
                    disconnection-count: (+ (get disconnection-count device) u1),
                    stability-score: (max u10 (- (get stability-score device) u20))
                })
        )
        false
    )
)

;; Calculate panic level based on response time and user profile
(define-private (calculate-panic-level (response-time uint) (panic-threshold uint) (severity uint))
    (let (
        (time-pressure (/ response-time u10))
        (severity-multiplier (* severity u10))
        (threshold-factor panic-threshold)
    )
        (min u100 (+ time-pressure severity-multiplier (- u100 threshold-factor)))
    )
)