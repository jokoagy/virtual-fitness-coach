;; Workout Planner Smart Contract
;; Module to design personalized workout programs

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-EXERCISE-NOT-FOUND (err u404))
(define-constant ERR-INVALID-INPUT (err u400))
(define-constant ERR-PROGRAM-NOT-FOUND (err u405))
(define-constant ERR-WORKOUT-NOT-FOUND (err u406))
(define-constant ERR-INVALID-DATE (err u407))

;; Data Variables
(define-data-var exercise-id-counter uint u0)
(define-data-var program-id-counter uint u0)
(define-data-var workout-id-counter uint u0)
(define-data-var template-id-counter uint u0)

;; Exercise database
(define-map exercises
    { exercise-id: uint }
    {
        name: (string-ascii 64),
        category: (string-ascii 32),
        muscle-groups: (string-ascii 128),
        equipment: (string-ascii 64),
        difficulty: (string-ascii 16),
        instructions: (string-ascii 512),
        safety-notes: (string-ascii 256),
        video-url: (string-ascii 128),
        created-by: principal,
        verified: bool
    }
)

;; Exercise variations and progressions
(define-map exercise-variations
    { exercise-id: uint, variation-id: uint }
    {
        variation-name: (string-ascii 64),
        difficulty-modifier: int,
        equipment-change: (string-ascii 64),
        instruction-notes: (string-ascii 256)
    }
)

;; User fitness profiles
(define-map user-profiles
    { user: principal }
    {
        fitness-level: (string-ascii 16),
        primary-goals: (string-ascii 128),
        available-equipment: (string-ascii 256),
        workout-frequency: uint,
        session-duration: uint,
        limitations: (string-ascii 256),
        preferences: (string-ascii 256)
    }
)

;; Workout programs
(define-map workout-programs
    { user: principal, program-id: uint }
    {
        program-name: (string-ascii 64),
        program-type: (string-ascii 32),
        duration-weeks: uint,
        sessions-per-week: uint,
        focus-areas: (string-ascii 128),
        difficulty-progression: (string-ascii 16),
        created-at: uint,
        last-updated: uint,
        active: bool
    }
)

;; Individual workout sessions
(define-map workout-sessions
    { user: principal, program-id: uint, session-id: uint }
    {
        session-name: (string-ascii 64),
        session-type: (string-ascii 32),
        estimated-duration: uint,
        difficulty-level: uint,
        focus-muscles: (string-ascii 128),
        equipment-needed: (string-ascii 128),
        warmup-time: uint,
        cooldown-time: uint
    }
)

;; Exercise sets within workout sessions
(define-map workout-exercises
    { user: principal, program-id: uint, session-id: uint, exercise-order: uint }
    {
        exercise-id: uint,
        sets: uint,
        reps-min: uint,
        reps-max: uint,
        weight-percentage: uint,
        rest-seconds: uint,
        tempo: (string-ascii 16),
        notes: (string-ascii 128)
    }
)

;; Workout templates for reuse
(define-map workout-templates
    { template-id: uint }
    {
        template-name: (string-ascii 64),
        category: (string-ascii 32),
        target-level: (string-ascii 16),
        duration-minutes: uint,
        equipment-required: (string-ascii 128),
        description: (string-ascii 256),
        created-by: principal,
        public: bool,
        rating: uint,
        usage-count: uint
    }
)

;; Progressive overload tracking
(define-map exercise-progression
    { user: principal, exercise-id: uint }
    {
        current-weight: uint,
        current-reps: uint,
        target-weight: uint,
        target-reps: uint,
        progression-rate: uint,
        last-progression: uint,
        plateau-count: uint
    }
)

;; Workout scheduling
(define-map workout-schedule
    { user: principal, date: uint }
    {
        program-id: uint,
        session-id: uint,
        scheduled-time: uint,
        status: (string-ascii 16),
        completion-percentage: uint,
        notes: (string-ascii 128)
    }
)

;; Private helper functions
(define-private (is-exercise-owner (exercise-id uint) (user principal))
    (match (map-get? exercises { exercise-id: exercise-id })
        exercise (is-eq (get created-by exercise) user)
        false
    )
)

(define-private (increment-exercise-counter)
    (let ((current-id (var-get exercise-id-counter)))
        (var-set exercise-id-counter (+ current-id u1))
        current-id
    )
)

(define-private (increment-program-counter)
    (let ((current-id (var-get program-id-counter)))
        (var-set program-id-counter (+ current-id u1))
        current-id
    )
)

(define-private (increment-workout-counter)
    (let ((current-id (var-get workout-id-counter)))
        (var-set workout-id-counter (+ current-id u1))
        current-id
    )
)

(define-private (increment-template-counter)
    (let ((current-id (var-get template-id-counter)))
        (var-set template-id-counter (+ current-id u1))
        current-id
    )
)

(define-private (is-valid-difficulty (difficulty (string-ascii 16)))
    (or (is-eq difficulty "beginner")
        (or (is-eq difficulty "intermediate")
            (is-eq difficulty "advanced"))
    )
)

(define-private (calculate-progression-weight (current-weight uint) (progression-rate uint))
    (+ current-weight (* current-weight (/ progression-rate u100)))
)

;; Public Functions

;; Add new exercise to database
(define-public (create-exercise
    (name (string-ascii 64))
    (category (string-ascii 32))
    (muscle-groups (string-ascii 128))
    (equipment (string-ascii 64))
    (difficulty (string-ascii 16))
    (instructions (string-ascii 512))
    (safety-notes (string-ascii 256))
    (video-url (string-ascii 128))
)
    (let ((exercise-id (increment-exercise-counter)))
        (if (is-valid-difficulty difficulty)
            (begin
                (map-set exercises
                    { exercise-id: exercise-id }
                    {
                        name: name,
                        category: category,
                        muscle-groups: muscle-groups,
                        equipment: equipment,
                        difficulty: difficulty,
                        instructions: instructions,
                        safety-notes: safety-notes,
                        video-url: video-url,
                        created-by: tx-sender,
                        verified: false
                    }
                )
                (ok exercise-id)
            )
            ERR-INVALID-INPUT
        )
    )
)

;; Create user fitness profile
(define-public (create-user-profile
    (fitness-level (string-ascii 16))
    (primary-goals (string-ascii 128))
    (available-equipment (string-ascii 256))
    (workout-frequency uint)
    (session-duration uint)
    (limitations (string-ascii 256))
    (preferences (string-ascii 256))
)
    (begin
        (map-set user-profiles
            { user: tx-sender }
            {
                fitness-level: fitness-level,
                primary-goals: primary-goals,
                available-equipment: available-equipment,
                workout-frequency: workout-frequency,
                session-duration: session-duration,
                limitations: limitations,
                preferences: preferences
            }
        )
        (ok true)
    )
)

;; Create personalized workout program
(define-public (create-workout-program
    (program-name (string-ascii 64))
    (program-type (string-ascii 32))
    (duration-weeks uint)
    (sessions-per-week uint)
    (focus-areas (string-ascii 128))
    (difficulty-progression (string-ascii 16))
)
    (let ((program-id (increment-program-counter)))
        (begin
            (map-set workout-programs
                { user: tx-sender, program-id: program-id }
                {
                    program-name: program-name,
                    program-type: program-type,
                    duration-weeks: duration-weeks,
                    sessions-per-week: sessions-per-week,
                    focus-areas: focus-areas,
                    difficulty-progression: difficulty-progression,
                    created-at: stacks-block-height,
                    last-updated: stacks-block-height,
                    active: true
                }
            )
            (ok program-id)
        )
    )
)

;; Add workout session to program
(define-public (create-workout-session
    (program-id uint)
    (session-name (string-ascii 64))
    (session-type (string-ascii 32))
    (estimated-duration uint)
    (difficulty-level uint)
    (focus-muscles (string-ascii 128))
    (equipment-needed (string-ascii 128))
    (warmup-time uint)
    (cooldown-time uint)
)
    (let ((session-id (increment-workout-counter)))
        (if (is-some (map-get? workout-programs { user: tx-sender, program-id: program-id }))
            (begin
                (map-set workout-sessions
                    { user: tx-sender, program-id: program-id, session-id: session-id }
                    {
                        session-name: session-name,
                        session-type: session-type,
                        estimated-duration: estimated-duration,
                        difficulty-level: difficulty-level,
                        focus-muscles: focus-muscles,
                        equipment-needed: equipment-needed,
                        warmup-time: warmup-time,
                        cooldown-time: cooldown-time
                    }
                )
                (ok session-id)
            )
            ERR-PROGRAM-NOT-FOUND
        )
    )
)

;; Add exercise to workout session
(define-public (add-exercise-to-session
    (program-id uint)
    (session-id uint)
    (exercise-order uint)
    (exercise-id uint)
    (sets uint)
    (reps-min uint)
    (reps-max uint)
    (weight-percentage uint)
    (rest-seconds uint)
    (tempo (string-ascii 16))
    (notes (string-ascii 128))
)
    (if (and 
            (is-some (map-get? workout-programs { user: tx-sender, program-id: program-id }))
            (is-some (map-get? workout-sessions { user: tx-sender, program-id: program-id, session-id: session-id }))
            (is-some (map-get? exercises { exercise-id: exercise-id }))
        )
        (begin
            (map-set workout-exercises
                { user: tx-sender, program-id: program-id, session-id: session-id, exercise-order: exercise-order }
                {
                    exercise-id: exercise-id,
                    sets: sets,
                    reps-min: reps-min,
                    reps-max: reps-max,
                    weight-percentage: weight-percentage,
                    rest-seconds: rest-seconds,
                    tempo: tempo,
                    notes: notes
                }
            )
            (ok true)
        )
        ERR-WORKOUT-NOT-FOUND
    )
)

;; Schedule workout for specific date
(define-public (schedule-workout
    (program-id uint)
    (session-id uint)
    (date uint)
    (scheduled-time uint)
)
    (if (and
            (is-some (map-get? workout-programs { user: tx-sender, program-id: program-id }))
            (is-some (map-get? workout-sessions { user: tx-sender, program-id: program-id, session-id: session-id }))
        )
        (begin
            (map-set workout-schedule
                { user: tx-sender, date: date }
                {
                    program-id: program-id,
                    session-id: session-id,
                    scheduled-time: scheduled-time,
                    status: "scheduled",
                    completion-percentage: u0,
                    notes: ""
                }
            )
            (ok true)
        )
        ERR-WORKOUT-NOT-FOUND
    )
)

;; Update exercise progression
(define-public (update-exercise-progression
    (exercise-id uint)
    (current-weight uint)
    (current-reps uint)
    (target-weight uint)
    (target-reps uint)
    (progression-rate uint)
)
    (if (is-some (map-get? exercises { exercise-id: exercise-id }))
        (begin
            (map-set exercise-progression
                { user: tx-sender, exercise-id: exercise-id }
                {
                    current-weight: current-weight,
                    current-reps: current-reps,
                    target-weight: target-weight,
                    target-reps: target-reps,
                    progression-rate: progression-rate,
                    last-progression: stacks-block-height,
                    plateau-count: u0
                }
            )
            (ok true)
        )
        ERR-EXERCISE-NOT-FOUND
    )
)

;; Mark workout as completed
(define-public (complete-workout (date uint) (completion-percentage uint) (notes (string-ascii 128)))
    (match (map-get? workout-schedule { user: tx-sender, date: date })
        schedule (begin
                    (map-set workout-schedule
                        { user: tx-sender, date: date }
                        (merge schedule {
                            status: "completed",
                            completion-percentage: completion-percentage,
                            notes: notes
                        })
                    )
                    (ok true)
                )
        ERR-WORKOUT-NOT-FOUND
    )
)

;; Create workout template
(define-public (create-workout-template
    (template-name (string-ascii 64))
    (category (string-ascii 32))
    (target-level (string-ascii 16))
    (duration-minutes uint)
    (equipment-required (string-ascii 128))
    (description (string-ascii 256))
    (public bool)
)
    (let ((template-id (increment-template-counter)))
        (begin
            (map-set workout-templates
                { template-id: template-id }
                {
                    template-name: template-name,
                    category: category,
                    target-level: target-level,
                    duration-minutes: duration-minutes,
                    equipment-required: equipment-required,
                    description: description,
                    created-by: tx-sender,
                    public: public,
                    rating: u0,
                    usage-count: u0
                }
            )
            (ok template-id)
        )
    )
)

;; Read-only functions

;; Get exercise details
(define-read-only (get-exercise (exercise-id uint))
    (map-get? exercises { exercise-id: exercise-id })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles { user: user })
)

;; Get workout program
(define-read-only (get-workout-program (user principal) (program-id uint))
    (map-get? workout-programs { user: user, program-id: program-id })
)

;; Get workout session
(define-read-only (get-workout-session (user principal) (program-id uint) (session-id uint))
    (map-get? workout-sessions { user: user, program-id: program-id, session-id: session-id })
)

;; Get workout exercise details
(define-read-only (get-workout-exercise (user principal) (program-id uint) (session-id uint) (exercise-order uint))
    (map-get? workout-exercises { user: user, program-id: program-id, session-id: session-id, exercise-order: exercise-order })
)

;; Get exercise progression
(define-read-only (get-exercise-progression (user principal) (exercise-id uint))
    (map-get? exercise-progression { user: user, exercise-id: exercise-id })
)

;; Get scheduled workout
(define-read-only (get-scheduled-workout (user principal) (date uint))
    (map-get? workout-schedule { user: user, date: date })
)

;; Get workout template
(define-read-only (get-workout-template (template-id uint))
    (map-get? workout-templates { template-id: template-id })
)

;; Get current counters
(define-read-only (get-exercise-counter)
    (var-get exercise-id-counter)
)

(define-read-only (get-program-counter)
    (var-get program-id-counter)
)

(define-read-only (get-workout-counter)
    (var-get workout-id-counter)
)

(define-read-only (get-template-counter)
    (var-get template-id-counter)
)

