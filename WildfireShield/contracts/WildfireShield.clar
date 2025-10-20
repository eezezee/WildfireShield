;; WildfireShield Smart Contract - Forest Protection System Deployment

;; Define deployment states
(define-constant STATE-BLUEPRINT u1)
(define-constant STATE-DEPLOYED u2)
(define-constant STATE-CANCELLED u3)
(define-constant STATE-TIMEOUT u4)

;; Error constants
(define-constant ERR_DEPLOYMENT_NOT_FOUND (err u400))
(define-constant ERR_QUOTA_EXCEEDED (err u401))
(define-constant ERR_DEPLOYMENT_ABORTED (err u402))
(define-constant ERR_NOT_RANGER_CHIEF (err u403))
(define-constant ERR_CHECKPOINTS_INCOMPLETE (err u404))
(define-constant ERR_INVALID_QUOTA (err u405))
(define-constant ERR_INVALID_CHECKPOINTS (err u406))
(define-constant ERR_INVALID_DONATION (err u407))
(define-constant ERR_INVALID_DEPLOYMENT_ID (err u408))
(define-constant ERR_INVALID_STATE (err u409))
(define-constant ERR_DEPLOYMENT_TIMEOUT (err u410))
(define-constant ERR_INVALID_DEADLINE (err u411))

(define-map protection-deployments 
    uint 
    {
        ranger-chief: principal, 
        funding-quota: uint, 
        donations-received: uint, 
        deployment-checkpoints: uint, 
        checkpoints-verified: uint,
        state: uint,
        cancelled: bool,
        cutoff-block: uint
    })

(define-map guardian-donations 
    {
        deployment-id: uint, 
        guardian: principal
    } 
    uint)

(define-data-var deployment-counter uint u0)

;; Validation helper functions
(define-private (is-valid-quota (quota uint))
    (> quota u0))

(define-private (is-valid-checkpoints (checkpoints uint))
    (and (> checkpoints u0) (<= checkpoints u10)))

(define-private (is-valid-deadline (deadline uint))
    (and 
        (> deadline u0)
        (<= deadline u52560)
    ))

(define-private (is-valid-deployment-id (deployment-id uint))
    (< deployment-id (var-get deployment-counter)))

(define-private (is-blueprinting (deployment uint))
    (let ((deployment-data (unwrap! (map-get? protection-deployments deployment) false)))
        (is-eq (get state deployment-data) STATE-BLUEPRINT)))

(define-private (is-timeout (deployment uint))
    (let ((deployment-data (unwrap! (map-get? protection-deployments deployment) false)))
        (and (is-eq (get state deployment-data) STATE-BLUEPRINT)
             (>= block-height (get cutoff-block deployment-data)))))

(define-public (setup-deployment (funding-quota uint) (deployment-checkpoints uint) (deadline uint))
    (begin
        (asserts! (is-valid-quota funding-quota) ERR_INVALID_QUOTA)
        (asserts! (is-valid-checkpoints deployment-checkpoints) ERR_INVALID_CHECKPOINTS)
        (asserts! (is-valid-deadline deadline) ERR_INVALID_DEADLINE)
        (let ((id (var-get deployment-counter)))
            (map-set protection-deployments id {
                ranger-chief: tx-sender, 
                funding-quota: funding-quota, 
                donations-received: u0, 
                deployment-checkpoints: deployment-checkpoints, 
                checkpoints-verified: u0,
                state: STATE-BLUEPRINT,
                cancelled: false,
                cutoff-block: (+ block-height deadline)
            })
            (var-set deployment-counter (+ id u1))
            (ok id)
        )
    )
)

(define-public (donate-to-deployment (deployment-id uint) (donation uint))
    (begin
        (asserts! (is-valid-deployment-id deployment-id) ERR_INVALID_DEPLOYMENT_ID)
        (asserts! (> donation u0) ERR_INVALID_DONATION)
        (asserts! (is-blueprinting deployment-id) ERR_INVALID_STATE)
        (asserts! (not (is-timeout deployment-id)) ERR_DEPLOYMENT_TIMEOUT)
        (let ((deployment (unwrap! (map-get? protection-deployments deployment-id) ERR_DEPLOYMENT_NOT_FOUND)))
            (let ((donations-received (get donations-received deployment)))
                (if (< donations-received (get funding-quota deployment))
                    (let ((new-donations (+ donations-received donation)))
                        (begin
                            (try! (stx-transfer? donation tx-sender (get ranger-chief deployment)))
                            (map-set protection-deployments deployment-id (merge deployment {donations-received: new-donations}))
                            (map-set guardian-donations {deployment-id: deployment-id, guardian: tx-sender} donation)
                            (ok true)
                        ))
                    (ok false)
                )
            )
        )
    )
)

(define-public (verify-checkpoint (deployment-id uint))
    (begin
        (asserts! (is-valid-deployment-id deployment-id) ERR_INVALID_DEPLOYMENT_ID)
        (asserts! (is-blueprinting deployment-id) ERR_INVALID_STATE)
        (asserts! (not (is-timeout deployment-id)) ERR_DEPLOYMENT_TIMEOUT)
        (let ((deployment (unwrap! (map-get? protection-deployments deployment-id) ERR_DEPLOYMENT_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get ranger-chief deployment)) ERR_NOT_RANGER_CHIEF)
            (let ((checkpoints-verified (get checkpoints-verified deployment))
                  (deployment-checkpoints (get deployment-checkpoints deployment)))
                (if (< checkpoints-verified deployment-checkpoints)
                    (let ((new-checkpoints-verified (+ checkpoints-verified u1)))
                        (map-set protection-deployments deployment-id 
                            (merge deployment {
                                checkpoints-verified: new-checkpoints-verified,
                                state: (if (is-eq new-checkpoints-verified deployment-checkpoints) 
                                            STATE-DEPLOYED 
                                            STATE-BLUEPRINT)
                            }))
                        (ok true))
                    ERR_CHECKPOINTS_INCOMPLETE
                )
            )
        )
    )
)

(define-public (collect-deployment-funds (deployment-id uint))
    (begin
        (asserts! (is-valid-deployment-id deployment-id) ERR_INVALID_DEPLOYMENT_ID)
        (asserts! (not (is-timeout deployment-id)) ERR_DEPLOYMENT_TIMEOUT)
        (let ((deployment (unwrap! (map-get? protection-deployments deployment-id) ERR_DEPLOYMENT_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get ranger-chief deployment)) ERR_NOT_RANGER_CHIEF)
            (asserts! (is-eq (get state deployment) STATE-DEPLOYED) ERR_CHECKPOINTS_INCOMPLETE)
            (let ((checkpoints-verified (get checkpoints-verified deployment))
                  (funding-quota (get funding-quota deployment))
                  (donations-received (get donations-received deployment)))
                (if (>= donations-received funding-quota)
                    (begin
                        (try! (stx-transfer? 
                            (* (/ checkpoints-verified (get deployment-checkpoints deployment)) donations-received) 
                            (get ranger-chief deployment) 
                            tx-sender))
                        (ok true))
                    (ok false)
                )
            )
        )
    )
)

(define-private (handle-guardian-refund (deployment-id uint))
    (let ((deployment (unwrap! (map-get? protection-deployments deployment-id) ERR_DEPLOYMENT_NOT_FOUND)))
        (if (or (< (get checkpoints-verified deployment) (get deployment-checkpoints deployment))
                (is-timeout deployment-id))
            (let ((donation (unwrap! (map-get? guardian-donations {deployment-id: deployment-id, guardian: tx-sender}) ERR_DEPLOYMENT_ABORTED)))
                (begin
                    (try! (stx-transfer? donation (get ranger-chief deployment) tx-sender))
                    (map-set protection-deployments deployment-id 
                        (merge deployment {
                            state: STATE-CANCELLED,
                            cancelled: true
                        }))
                    (ok true))
            )
            (ok false)
        )
    )
)

(define-public (claim-refund (deployment-id uint))
    (begin
        (asserts! (is-valid-deployment-id deployment-id) ERR_INVALID_DEPLOYMENT_ID)
        (let ((deployment (unwrap! (map-get? protection-deployments deployment-id) ERR_DEPLOYMENT_NOT_FOUND)))
            (if (is-eq (get state deployment) STATE-BLUEPRINT)
                (handle-guardian-refund deployment-id)
                ERR_INVALID_STATE
            )
        )
    )
)