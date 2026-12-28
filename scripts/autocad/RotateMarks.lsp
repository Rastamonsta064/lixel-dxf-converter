;;; RotateMarks - AutoCAD for Windows (Visual LISP).
;;; Each mark is selected separately. All its entities rotate together.
;;; Relative angle in degrees; positive = CCW around current UCS Z.
;;; Align mode uses a selected LINE as reference, parallel to target angle.
(vl-load-com)

(defun rm:mid (a b)
  (mapcar '(lambda (x y) (* 0.5 (+ x y))) a b))

(defun rm:default (ss / i e d typ circles lines)
  (setq i 0)
  (repeat (sslength ss)
    (setq e (ssname ss i) d (entget e) typ (cdr (assoc 0 d)))
    (cond
      ((= typ "CIRCLE")
       (setq circles (cons (trans (cdr (assoc 10 d)) e 1) circles)))
      ((= typ "LINE")
       (setq lines (cons (trans (rm:mid (cdr (assoc 10 d))
                                       (cdr (assoc 11 d))) 0 1) lines))))
    (setq i (1+ i)))
  (cond ((= (length circles) 1) (car circles))
        ((and (null circles) (= (length lines) 1)) (car lines))))

(defun rm:locked (ss / i d layer result)
  (setq i 0)
  (repeat (sslength ss)
    (setq d (entget (ssname ss i))
          layer (tblsearch "LAYER" (cdr (assoc 8 d))))
    (if (and layer (/= 0 (logand 4 (cdr (assoc 70 layer)))))
      (setq result T))
    (setq i (1+ i)))
  result)

(defun rm:refangle (ss / picked e d a b result done)
  (while (not done)
    (setq picked (entsel "\nPick separator LINE in this mark <skip>: "))
    (cond
      ((null picked) (setq done T))
      ((and (ssmemb (car picked) ss)
            (= "LINE" (cdr (assoc 0 (setq d (entget (car picked)))))))
       (setq a (trans (cdr (assoc 10 d)) 0 1)
             b (trans (cdr (assoc 11 d)) 0 1))
       (if (> (distance (list (car a) (cadr a)) (list (car b) (cadr b))) 1e-10)
         (setq result (atan (- (cadr b) (cadr a)) (- (car b) (car a)))
               done T)
         (princ "\nLine has no usable XY direction.")))
      (T (princ "\nPick a LINE belonging to this selection."))))
  result)

(defun rm:parallel-delta (target current / d)
  (setq d (- target current))
  (while (> d (/ pi 2.0)) (setq d (- d pi)))
  (while (< d (- (/ pi 2.0))) (setq d (+ d pi)))
  d)

(defun rm:rotate (ss pivot delta / i o result done failed r)
  (setq i 0 pivot (vlax-3d-point (trans pivot 1 0)))
  (while (and (< i (sslength ss)) (not failed))
    (setq o (vlax-ename->vla-object (ssname ss i))
          result (vl-catch-all-apply 'vla-Rotate (list o pivot delta)))
    (if (vl-catch-all-error-p result)
      (setq failed (vl-catch-all-error-message result))
      (setq done (cons o done)))
    (setq i (1+ i)))
  (if failed
    (progn
      (princ (strcat "\nRotation failed: " failed "\nReverting this mark..."))
      (foreach o done
        (setq r (vl-catch-all-apply 'vla-Rotate (list o pivot (- delta))))
        (if (vl-catch-all-error-p r)
          (princ "\nRollback failed for an object. Use UNDO immediately.")))
      nil)
    T))

(defun c:ROTATEMARK (/ *error* doc undo mode degrees target ss pivot def
                       ref delta count)
  (defun *error* (msg)
    (sssetfirst nil nil)
    (if undo (progn (vla-EndUndoMark doc) (setq undo nil)))
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*BREAK*")))
      (princ (strcat "\nError: " msg)))
    (princ "\nCompleted marks remain changed; U will undo this session.")
    (princ))
  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object))
        count 0)
  (sssetfirst nil nil)
  (initget "Relative Align")
  (setq mode (getkword "\nMode [Relative/Align] <Relative>: "))
  (if (null mode) (setq mode "Relative"))
  (setq degrees (getreal (if (= mode "Align")
      "\nTarget line direction (degrees from UCS X): "
      "\nRelative rotation in degrees (+CCW, -CW): ")))
  (if degrees
    (progn
      (setq target (* pi (/ degrees 180.0)))
      (vla-StartUndoMark doc)
      (setq undo T)
      (princ "\nSelect ONE complete mark at a time. Enter at empty selection to finish.")
      (while (progn
               (princ "\nSelect all entities of ONE mark, then Enter: ")
               (setq ss (ssget)))
        (cond
          ((rm:locked ss) (princ "\nSkipped: selection includes locked-layer entities."))
          (T
           (setq ref nil delta target)
           (if (= mode "Align")
             (progn
               (setq ref (rm:refangle ss))
               (setq delta (if ref (rm:parallel-delta target ref)))))
           (if delta
             (progn
               (setq def (rm:default ss))
               (if def
                 (progn
                   (setq pivot (getpoint def "\nPick exact pivot or Enter for detected center: "))
                   (if (null pivot) (setq pivot def)))
                 (setq pivot (getpoint "\nPick exact pivot (CEN/MID/INT) <skip>: ")))
               (if pivot
                 (if (rm:rotate ss pivot delta)
                   (progn
                     (setq count (1+ count))
                     (princ (strcat "\nRotated mark " (itoa count) "."))))
                 (princ "\nSkipped: no pivot.")))
             (princ "\nSkipped: no reference line.")))))
      (vla-EndUndoMark doc)
      (setq undo nil)
      (princ (strcat "\nDone. Marks rotated: " (itoa count) ". U undoes the session."))))
  (princ))

(princ "\nRotateMarks loaded. Command: ROTATEMARK")
(princ)
