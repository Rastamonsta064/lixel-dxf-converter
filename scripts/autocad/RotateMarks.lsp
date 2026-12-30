;;; RotateMarks v2.1 - AutoCAD for Windows (Visual LISP).
;;; Each mark is selected separately. All its entities rotate together.
;;; Relative angle in degrees; positive = CCW around current UCS Z.
;;; Align or Perpendicular: two points, line/polyline or numeric angle.
;;; ROTATEMARKPERP and RMP immediately start the perpendicular mode.
;;; Rotate one complete mark at a time; use Flip for a 180 degree turn.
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

(defun rm:xy-angle (v)
  (if (> (+ (abs (car v)) (abs (cadr v))) 1e-10)
    (atan (cadr v) (car v))))

(defun rm:between (a b)
  (rm:xy-angle (mapcar '- b a)))

(defun rm:entity-angle (e / d typ a v)
  (setq d (entget e) typ (cdr (assoc 0 d)))
  (cond
    ((= typ "LINE")
     (rm:between (trans (cdr (assoc 10 d)) 0 1)
                 (trans (cdr (assoc 11 d)) 0 1)))
    ((member typ '("TEXT" "INSERT" "ATTRIB" "ATTDEF"))
     (setq a (cond ((cdr (assoc 50 d))) (0.0)))
     (rm:xy-angle (trans (list (cos a) (sin a) 0.0) e 1 T)))
    ((= typ "MTEXT")
     (if (setq v (cdr (assoc 11 d)))
       (rm:xy-angle (trans v 0 1 T))))))

(defun rm:wall-angle (picked / e typ p closest param v start end)
  (setq e (car picked) typ (cdr (assoc 0 (entget e))))
  (cond
    ((= typ "LINE") (rm:entity-angle e))
    ((member typ '("LWPOLYLINE" "POLYLINE"))
     (setq p (trans (cadr picked) 1 0)
           closest (vlax-curve-getClosestPointTo e p)
           param (vlax-curve-getParamAtPoint e closest)
           start (vlax-curve-getStartParam e)
           end (vlax-curve-getEndParam e))
     (if (and param start end (> (- end start) 1e-8))
       (progn
         ;; Use the local tangent at the picked segment.
         ;; Move slightly inside at curve endpoints.
         (setq param (max (+ start 1e-8) (min (- end 1e-8) param))
               v (vlax-curve-getFirstDeriv e param))
         (if v (rm:xy-angle (trans v 0 1 T))))))))

(defun rm:target (/ method a b picked result done deg)
  (initget "Points Line Angle")
  (setq method (getkword "\nTarget direction [Points/Line/Angle] <Points>: "))
  (cond
    ((= method "Angle")
     (if (setq deg (getreal "\nTarget angle in degrees from UCS X: "))
       (* pi (/ deg 180.0))))
    ((= method "Line")
     (while (not done)
       (setq picked (entsel "\nPick target LINE or polyline segment <cancel>: "))
       (if (null picked)
         (setq done T)
         (progn
           (setq result (vl-catch-all-apply 'rm:wall-angle (list picked)))
           (if (or (vl-catch-all-error-p result) (null result))
             (progn (setq result nil)
                    (princ "\nNo usable direction. Pick a LINE or polyline segment."))
             (setq done T)))))
     result)
    (T
     (if (setq a (getpoint "\nFirst point on target direction <cancel>: "))
       (while (not done)
         (setq b (getpoint a "\nSecond point on target direction <cancel>: "))
         (cond
           ((null b) (setq done T))
           ((setq result (rm:between a b)) (setq done T))
           (T (princ "\nPoints must have different XY coordinates.")))))
     result)))

(defun rm:parallel-delta (target current / d)
  (setq d (- target current))
  (while (> d (/ pi 2.0)) (setq d (- d pi)))
  (while (< d (- (/ pi 2.0))) (setq d (+ d pi)))
  d)

(defun rm:readable-angle (a)
  (rm:parallel-delta a 0.0))

(defun rm:direct-delta (target current / d)
  (setq d (- target current))
  (while (> d pi) (setq d (- d (* 2.0 pi))))
  (while (< d (- pi)) (setq d (+ d (* 2.0 pi))))
  d)

(defun rm:refangle (ss / i e typ a refs ref consistent picked done lines)
  ;; Infer the baseline for text pairs, with at most one parallel separator.
  ;; A single block uses its insertion rotation. Other marks: ask for reference.
  (setq i 0 consistent T)
  (repeat (sslength ss)
    (setq e (ssname ss i) typ (cdr (assoc 0 (entget e))))
    (cond
      ((or (member typ '("TEXT" "MTEXT" "ATTRIB" "ATTDEF"))
           (and (= typ "INSERT") (= (sslength ss) 1)))
       (if (setq a (rm:entity-angle e))
         (setq refs (cons a refs))
         (setq consistent nil)))
      ((= typ "LINE")
       (if (setq a (rm:entity-angle e))
         (setq lines (cons a lines))
         (setq consistent nil)))
      (T (setq consistent nil)))
    (setq i (1+ i)))
  (if refs
    (progn
      (setq ref (car refs))
      (foreach a refs
        (if (> (abs (rm:direct-delta a ref)) 1e-5)
          (setq consistent nil)))))
  (if (> (length lines) 1) (setq consistent nil))
  (if (and ref lines
           (> (abs (rm:parallel-delta (car lines) ref)) 1e-5))
    (setq consistent nil))
  (if (and consistent ref)
    ref
    (progn
      (setq ref nil)
      (while (not done)
        (setq picked (entsel "\nPick reference TEXT, LINE or block within mark <skip>: "))
        (cond
          ((null picked) (setq done T))
          ((and (ssmemb (car picked) ss)
                (setq ref (rm:entity-angle (car picked))))
           (setq done T))
          (T (princ "\nPick a supported object belonging to this mark."))))
      ref)))

(defun rm:box-center (ss / i o lo hi result low high ok)
  (setq i 0 ok T)
  (repeat (sslength ss)
    (setq o (vlax-ename->vla-object (ssname ss i))
          result (vl-catch-all-apply 'vla-GetBoundingBox (list o 'lo 'hi)))
    (if (vl-catch-all-error-p result)
      (setq ok nil)
      (progn
        (setq lo (vlax-safearray->list lo)
              hi (vlax-safearray->list hi))
        (setq low (if low (mapcar 'min low lo) lo)
              high (if high (mapcar 'max high hi) hi))))
    (setq i (1+ i)))
  (if (and ok low high) (trans (rm:mid low high) 0 1)))

(defun rm:pivot-default (ss / e d)
  (setq e (ssname ss 0) d (entget e))
  (cond
    ((and (= (sslength ss) 1) (= "INSERT" (cdr (assoc 0 d))))
     (trans (cdr (assoc 10 d)) e 1))
    ((rm:default ss))
    (T (rm:box-center ss))))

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

(defun rm:run (mode / *error* doc undo degrees target orient ss pivot def
                       ref delta count)
  (defun *error* (msg)
    (sssetfirst nil nil)
    (if undo (progn (vla-EndUndoMark doc) (setq undo nil)))
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*BREAK*")))
      (princ (strcat "\nError: " msg)))
    (if (and count (> count 0)) (princ "\nCompleted marks remain changed; U will undo this session."))
    (princ))
  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object))
        count 0)
  (sssetfirst nil nil)
  (if (null mode)
    (progn
      (initget "Align Perpendicular Relative Flip")
      (setq mode (getkword "\nMode [Align/Perpendicular/Relative/Flip] <Align>: "))
      (if (null mode) (setq mode "Align"))))
  (cond
    ((member mode '("Align" "Perpendicular"))
     (if (setq target (rm:target))
       (progn
         (if (= mode "Perpendicular")
           (setq target (+ target (/ pi 2.0))))
         (initget "Readable Forward Reverse Nearest")
         (setq orient (getkword "\nOrientation [Readable/Forward/Reverse/Nearest] <Readable>: ")))))
    ((= mode "Flip") (setq target pi))
    (T
     (if (setq degrees (getreal "\nRelative rotation in degrees (+CCW, -CW): "))
       (setq target (* pi (/ degrees 180.0))))))
  (if target
    (progn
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
           (if (member mode '("Align" "Perpendicular"))
             (progn
               (setq ref (rm:refangle ss))
               (setq delta
                 (if ref
                   (cond
                     ((= orient "Forward") (rm:direct-delta target ref))
                     ((= orient "Reverse") (rm:direct-delta (+ target pi) ref))
                     ((= orient "Nearest") (rm:parallel-delta target ref))
                     (T (rm:direct-delta (rm:readable-angle target) ref)))))))
           (if delta
             (progn
               (setq def (rm:pivot-default ss))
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
             (princ "\nSkipped: no reference direction.")))))
      (vla-EndUndoMark doc)
      (setq undo nil)
      (princ (strcat "\nDone. Marks rotated: " (itoa count) "."))
      (if (> count 0) (princ " U undoes the session."))))
  (princ))

(defun c:ROTATEMARK () (rm:run nil))
(defun c:ROTATEMARKPERP () (rm:run "Perpendicular"))
(defun c:RMP () (rm:run "Perpendicular"))

(princ "\nRotateMarks v2.1 loaded. Commands: ROTATEMARK, ROTATEMARKPERP, RMP")
(princ)
