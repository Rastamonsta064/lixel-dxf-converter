;;; HROT v1.0 - Pair alignment for kerb elevation labels
;;; AutoCAD for Windows. 2D TEXT, Middle Center, standard XY plane.
;;; HROT: align pairs; HROTRESET: restore original label XY/Z and rotation.
;;; All prompts are ASCII for compatibility with older AutoCAD installations.
(vl-load-com)

(defun hr:val (code data default / item)
  (if (setq item (assoc code data)) (cdr item) default))

(defun hr:put (code value data / item)
  (cond
    ((setq item (assoc code data)) (subst (cons code value) item data))
    ((and (= code 50) (setq item (assoc 40 data)))
     ;; Optional rotation belongs to the AcDbText subclass before XData.
     (apply 'append
       (mapcar '(lambda (pair)
                  (if (= (car pair) 40) (list pair (cons code value)) (list pair))) data)))
    (T (append data (list (cons code value))))))

(defun hr:xy (p) (list (car p) (cadr p) 0.0))
(defun hr:add (a b) (mapcar '+ a b))
(defun hr:sub (a b) (mapcar '- a b))
(defun hr:mul (a k) (mapcar '(lambda (v) (* v k)) a))
(defun hr:dot (a b) (+ (* (car a) (car b)) (* (cadr a) (cadr b))))
(defun hr:length (a) (sqrt (hr:dot a a)))
(defun hr:unit (a / len)
  (if (> (setq len (hr:length a)) 1e-9) (hr:mul a (/ 1.0 len))))
(defun hr:mid (a b) (hr:mul (hr:add a b) 0.5))
(defun hr:angle (u / a)
  (setq a (atan (cadr u) (car u)))
  (if (< a 0.0) (+ a (* 2.0 pi)) a))

(defun hr:locked-p (data / rec)
  (setq rec (tblsearch "LAYER" (hr:val 8 data "0")))
  (/= 0 (logand 4 (hr:val 70 rec 0))))

(defun hr:text-p (data)
  (and data
       (= "TEXT" (hr:val 0 data ""))
       (= 1 (hr:val 72 data 0))
       (= 2 (hr:val 73 data 0))
       (assoc 11 data)
       (equal (hr:val 210 data '(0.0 0.0 1.0)) '(0.0 0.0 1.0) 1e-8)
       (> (hr:val 40 data 0.0) 0.0)
       (not (hr:locked-p data))))

(defun hr:pick-text (message exclude / pick data result done)
  (while (not done)
    (setq pick (entsel message))
    (cond
      ((null pick) (setq done T))
      ((equal (car pick) exclude) (princ "\nPick a different label."))
      ((hr:text-p (setq data (entget (car pick))))
       (setq result (car pick) done T))
      (T (princ "\nSelect an unlocked Middle Center TEXT in the XY plane."))))
  result)

(defun hr:segment (pick / e data typ p obj cp par lo hi i a b m u)
  (setq e (car pick) data (entget e) typ (hr:val 0 data "")
        p (trans (cadr pick) 1 0))
  (cond
    ((= typ "LINE")
     (setq a (hr:val 10 data nil) b (hr:val 11 data nil)))
    ((member typ '("LWPOLYLINE" "POLYLINE"))
     (setq obj (vlax-ename->vla-object e)
           cp (vlax-curve-getClosestPointTo obj p))
     (if cp
       (progn
         (setq par (vlax-curve-getParamAtPoint obj cp)
               lo (vlax-curve-getStartParam obj)
               hi (vlax-curve-getEndParam obj))
         (if (and par lo hi (> (- hi lo) 0.999999))
           (progn
             (setq i (max lo (min (+ lo (fix (- par lo))) (- hi 1.0)))
                   a (vlax-curve-getPointAtParam obj i)
                   b (vlax-curve-getPointAtParam obj (+ i 1.0))
                   m (vlax-curve-getPointAtParam obj (+ i 0.5)))
             ;; Reject arc/spline segments; a chord is not their tangent.
             (if (or (not a) (not b) (not m)
                     (> (distance (hr:xy m) (hr:mid (hr:xy a) (hr:xy b)))
                        1e-6))
               (setq a nil b nil))))))))
  (if (and a b (setq u (hr:unit (hr:sub (hr:xy b) (hr:xy a)))))
    (list (hr:xy a) (hr:xy b) u)))

(defun hr:pick-segment (/ pick result done)
  (while (not done)
    (setq pick (entsel "\nPick the kerb LINE or straight polyline segment <cancel pair>: "))
    (cond
      ((not pick) (setq done T))
      (T
       (setq result (vl-catch-all-apply 'hr:segment (list pick)))
       (if (or (vl-catch-all-error-p result) (not result))
         (progn (setq result nil)
                (princ "\nPick a straight, non-zero-length segment away from a vertex."))
         (setq done T)))))
  result)

(defun hr:station (seg p / a b u len k)
  (setq a (car seg) b (cadr seg) u (caddr seg)
        len (hr:length (hr:sub b a))
        k (max 0.0 (min len (hr:dot (hr:sub (hr:xy p) a) u))))
  (hr:add a (hr:mul u k)))

(defun hr:backup (data / x item)
  (setq x (assoc -3 data))
  (if x
    (progn
      (setq item (assoc "HROT_ORIGINAL" (cdr x)))
      (if (and item (assoc 1010 (cdr item)) (assoc 1040 (cdr item)))
        (list (cdr (assoc 1010 (cdr item)))
              (cdr (assoc 1040 (cdr item))))))))

(defun hr:set-text (e p ang / data old)
  (setq data (entget e '("HROT_ORIGINAL")))
  (if (not (hr:text-p data))
    nil
    (progn
      ;; Save the initial alignment point & rotation once, in entity XData.
      (if (not (hr:backup data))
        (progn
          (setq old (list "HROT_ORIGINAL"
                          (cons 1010 (hr:val 11 data nil))
                          (cons 1040 (hr:val 50 data 0.0))))
          (setq data (hr:put -3 (list old) data))))
      ;; TEXT Middle Center uses group 11; AutoCAD recalculates group 10.
      (setq data (hr:put 11 p data)
            data (hr:put 50 ang data))
      (if (entmod data) (progn (entupd e) T)))))

(defun hr:restore-text (e / data orig)
  (setq data (entget e '("HROT_ORIGINAL")))
  (if (and (hr:text-p data) (setq orig (hr:backup data)))
    (progn
      (setq data (hr:put 11 (car orig) data)
            data (hr:put 50 (cadr orig) data))
      (if (entmod data) (progn (entupd e) T)))))

(defun hr:target (center normal dist z / p)
  (setq p (hr:add center (hr:mul normal dist)))
  (list (car p) (cadr p) z))

(defun hr:apply-pair (e1 e2 center normal s ang h1 h2 gap z1 z2 / a b old1)
  (setq a (hr:target center normal (* s (+ gap (/ h1 2.0))) z1)
        b (hr:target center normal (* (- s) (+ gap (/ h2 2.0))) z2)
        old1 (entget e1 '("HROT_ORIGINAL")))
  (cond
    ((not (hr:set-text e1 a ang)) nil)
    ((not (hr:set-text e2 b ang))
     ;; Prevent a half-completed pair if the second update fails.
     ;; Restore position/angle from the snapshot; initial XData may remain.
     (hr:set-text e1 (hr:val 11 old1 nil) (hr:val 50 old1 0.0))
     nil)
    (T T)))

(defun c:HROT (/ *error* opened running e1 e2 d1 d2 seg p1 p2 center u normal
                 dir delta ang h1 h2 z1 z2 gap s option val changed)
  (defun *error* (msg)
    (if opened (progn (command-s "_.UNDO" "_End") (setq opened nil)))
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*BREAK*")))
      (princ (strcat "\nHROT: " msg)))
    (princ "\nHROT ended. Use U to undo the last completed/edited pair if needed.")
    (princ))
  (if (or (= 0 (logand 1 (getvar "UNDOCTL")))
          (/= 0 (logand 8 (getvar "UNDOCTL"))))
    (princ "\nEnable full UNDO and close any open undo group first. No changes made.")
    (progn
      (setq running T)
      (princ "\nHROT - Align kerb elevation pairs. First label goes to the left of reading direction.")
      (while running
        (setq e1 (hr:pick-text "\nSelect FIRST elevation TEXT <finish>: " nil))
        (if (not e1)
          (setq running nil)
          (progn
            (setq e2 (hr:pick-text "\nSelect SECOND elevation TEXT <cancel pair>: " e1))
            (if (and e2 (setq seg (hr:pick-segment)))
              (progn
                (setq d1 (entget e1) d2 (entget e2)
                      p1 (hr:val 11 d1 nil) p2 (hr:val 11 d2 nil)
                      h1 (hr:val 40 d1 0.0) h2 (hr:val 40 d2 0.0)
                      z1 (caddr p1) z2 (caddr p2)
                      center (hr:station seg (hr:mid p1 p2))
                      u (caddr seg))
                ;; Default direction is rightward, or upward for a vertical line.
                (if (or (< (car u) -1e-9)
                        (and (equal (car u) 0.0 1e-9) (< (cadr u) 0.0)))
                  (setq u (hr:mul u -1.0)))
                (setq dir (getpoint (trans center 0 1)
                          "\nClick toward the END of the reading direction <auto>: "))
                (if dir
                  (progn
                    (setq delta (hr:sub (hr:xy (trans dir 1 0)) center))
                    (if (< (hr:dot delta u) 0.0) (setq u (hr:mul u -1.0)))))
                (setq normal (list (- (cadr u)) (car u) 0.0)
                      ang (hr:angle u)
                      s 1.0
                      gap (if (and (boundp '*hr:gap*) (numberp *hr:gap*))
                            *hr:gap* (* 0.25 (max h1 h2))))
                (command-s "_.UNDO" "_Begin")
                (setq opened T)
                (regapp "HROT_ORIGINAL")
                (if (hr:apply-pair e1 e2 center normal s ang h1 h2 gap z1 z2)
                  (progn
                    (setq changed T)
                    (while changed
                      (initget "Flip Swap Distance Position Next Exit")
                      (setq option (getkword
                        (strcat "\n[Flip/Swap/Distance/Position/Next/Exit] <Next> (gap "
                                (rtos gap 2 3) "): ")))
                      (cond
                        ((or (not option) (= option "Next")) (setq changed nil))
                        ((= option "Exit") (setq changed nil running nil))
                        (T
                         (cond
                           ((= option "Flip")
                            (setq ang (rem (+ ang pi) (* 2.0 pi))))
                           ((= option "Swap") (setq s (- s)))
                           ((= option "Position")
                            (setq val (getpoint (trans center 0 1)
                                        "\nPick a new position along the same kerb segment: "))
                            (if val (setq center (hr:station seg (trans val 1 0)))))
                           ((= option "Distance")
                            (initget 4)
                            (setq val (getdist (strcat "\nNew nominal gap <"
                                               (rtos gap 2 3) ">: ")))
                            (if val (setq gap val *hr:gap* val))))
                         (if (not (hr:apply-pair e1 e2 center normal s ang h1 h2 gap z1 z2))
                           (progn (princ "\nUpdate failed; use U if necessary.")
                                  (setq changed nil running nil)))))))
                  (princ "\nPair not updated. Check text/layers."))
                (command-s "_.UNDO" "_End")
                (setq opened nil))))))
      (princ "\nHROT finished.")))
  (princ))

(defun c:HROTRESET (/ *error* opened ss i n)
  (defun *error* (msg)
    (if opened (progn (command-s "_.UNDO" "_End") (setq opened nil)))
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*BREAK*")))
      (princ (strcat "\nHROTRESET: " msg)))
    (princ))
  (if (or (= 0 (logand 1 (getvar "UNDOCTL")))
          (/= 0 (logand 8 (getvar "UNDOCTL"))))
    (princ "\nEnable full UNDO and close any open undo group first. No changes made.")
    (progn
      (princ "\nSelect labels to restore to their first pre-HROT position: ")
      (if (setq ss (ssget '((0 . "TEXT"))))
        (progn
          (command-s "_.UNDO" "_Begin")
          (setq opened T i 0 n 0)
          (while (< i (sslength ss))
            (if (hr:restore-text (ssname ss i)) (setq n (1+ n)))
            (setq i (1+ i)))
          (command-s "_.UNDO" "_End")
          (setq opened nil)
          (princ (strcat "\nRestored " (itoa n) " of " (itoa (sslength ss))
                        " selected labels."))))))
  (princ))

(princ "\nLoaded HROT v1.0. Commands: HROT, HROTRESET.")
(princ)
