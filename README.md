# LMT — Live Magno Tracking

**Fly heading and head-angle tracking for magnetically tethered flying *Drosophila***

MATLAB tools that track a **magnetically tethered fruit fly** from a top-down camera and measure two angles in every frame:

- **Body heading** (0–360°): which way the fly is pointing as it turns freely in yaw on the magnetic tether.
- **Head angle** (relative to the body): how far the head is turned left or right of the body axis.

The repository has two ways to run it:

| Mode | Script | Use it for |
|---|---|---|
| **Live (online)** | `LMTFlyDetection.m` | Tracking straight from a FLIR/Spinnaker camera during an experiment, with the tracking drawn on each frame as it runs |
| **Offline (batch)** | `MagnoFlyTracking.m` → `MFTfunction.m` | Processing a folder of recorded `.avi` / `.mat` videos with one calibration, and saving the angles for analysis |

The fly sits inside a cylindrical LED arena ([Reiser Lab Modular LED Display, G3](https://reiserlab.org/Modular-LED-Display/G3/)) that shows visual patterns while the fly steers.

---

## Demo

### Live tracking inside the LED arena

<p align="center">
  <img src="media/example_LMT.gif" width="420" alt="Live tracking of a magnetically tethered fly"/>
</p>

A phone recording of `LMTFlyDetection.m` running during an experiment. **Right:** the raw camera preview (Spinnaker, 420 × 420 px ROI). **Left:** the live tracking display, where the **blue line** is the body heading, the **green dot** is the head centre and the **green segment** joins the two eyes (it gives the head angle).
▶ [Full-quality video (`example_LMT.mp4`)](example_LMT.mp4)

### Offline tracking during a revolving background

<p align="center">
  <img src="media/example_tracked.gif" width="720" alt="Tracked fly during a revolving background"/>
</p>

A fly tracked over **25 s while a motion-defined bar revolves around it at 112°/s**. **Left:** the fly and the arena pattern. **Top right:** the tracked heading (white) against the position of the moving bar (grey). **Bottom right:** the heading error, i.e. the angular difference between fly and bar.
▶ [Full-quality video (`example_tracked.mp4`)](example_tracked.mp4)

---

## Repository contents

```
LMT/
├── LMTFlyDetection.m          # Live tracking from the camera (online)
├── MagnoFlyTracking.m         # Batch driver: pick videos, calibrate once, track all
├── MFTfunction.m              # Core offline tracking function (one video → angles)
├── BlobAngPrevComputation.m   # Helper: resolves the 180° ellipse ambiguity from the previous frame
├── OMTFlyDetection.m          # Earlier single-video offline script (fixed parameters, kept for reference)
├── VideosExample/             # Example recordings (.avi and .mat; not tracked in git, too large)
├── VideosExample_Angles/      # Example output created by MagnoFlyTracking.m
├── media/                     # GIF previews used in this README
├── example_LMT.mp4            # Live-tracking demo (phone recording)
└── example_tracked.mp4        # Offline-tracking demo (revolving background)
```

---

## Requirements

- **MATLAB** (developed with R2021a)
- **Image Processing Toolbox**: `imadjust`, `imgaussfilt`, `imbinarize`, `bwselect`, `regionprops`
- **Computer Vision Toolbox**: `detectSURFFeatures`, `selectStrongest`, `insertShape`, `vision.VideoPlayer`

For **live** tracking you also need:

- **Image Acquisition Toolbox** with the **FLIR Spinnaker** adaptor (`mwspinnakerimaq`)
- **Data Acquisition Toolbox** (the script calls `daqreset` at startup)
- A FLIR/Point Grey camera that can stream `Mono8` (the setup used here runs at 100 fps)

---

## Quick start

### Offline batch tracking

1. Open MATLAB and run:
   ```matlab
   MagnoFlyTracking
   ```
2. In the file dialog, select **one or more** videos from the same folder (`.avi`, or `.mat` files that contain a `vidData` array of size `H × W × 1 × N`).
3. The first frame of the **first** video opens. **Click the centre of the left eye and then the right eye** (two clicks).
4. The inter-eye distance you clicked sets the eye-detection limits, and those limits are reused **for every video in the batch**. This assumes the same rig, magnification and fly size across the batch.
5. Each video is tracked in turn (the tracking is drawn while it runs if `ImagesPlot = 1`). If a video cannot be tracked (for example a corrupt file), it is skipped with an error message, nothing is saved for it, and all skipped videos are listed at the end. Results are saved to a sibling folder:
   ```
   <your_video_folder>_Angles/Angle_<video_name>.mat
   ```

### Live tracking

1. Connect the camera and check the settings at the top of `LMTFlyDetection.m`:
   ```matlab
   vid.ROIPosition         = [148 60 420 420];  % [x-offset y-offset width height] centred on the fly
   src.AcquisitionFrameRate = 100;
   src.Gain                = 40;
   NrFrames                = 5000;              % number of frames to track
   MaxEyesDist = 85;  MinEyesDist = 70;         % inter-eye distance limits (pixels)
   threshold   = 0.5;                           % body binarisation threshold
   ```
2. Run `LMTFlyDetection`. A camera preview opens first, then a `vision.VideoPlayer` window shows each frame with the tracking drawn on it.
3. When the run finishes, the body heading (blue) and head angle (green) are plotted, and the per-frame results stay in the `Track` struct in the workspace.

> **Tip:** The live script uses fixed eye-distance limits. To calibrate for a new rig or magnification, run the offline script once on a short recording and copy `MaxEyesDist` / `MinEyesDist` into `LMTFlyDetection.m`.

---

## Output

### Offline: `AngleComputed` (2 × N frames)

| Row | Quantity | Range | Notes |
|---|---|---|---|
| 1 | **Body heading** | 0–360° | `NaN` only on frames where no fly is found (e.g. empty or dark frames) |
| 2 | **Head angle relative to the body** | −90° to 90° (+ = CCW, − = CW) | `NaN` on frames where the two eyes were not reliably detected |

There is always one column per video frame, so the output lines up with the video even when some frames could not be tracked.

Example (`VideosExample_Angles/`): a 1,016-frame recording gives a `2 × 1016` matrix, e.g. heading ≈ 189°, head angle ≈ −2°.

### Live: `Track` struct (one entry per frame)

| Field | Meaning |
|---|---|
| `location`, `scale` | Positions and scales of the SURF keypoints taken as eyes |
| `Hcenter` | Head centre (midpoint between the eyes) |
| `centroid` | Body centroid from blob analysis |
| `SURFAng` | Heading from the centroid → head vector |
| `Bangle` | **Final body heading** (0–360°) |
| `Hangle` | **Head angle relative to the body** |

### Angle convention

Angles follow image coordinates seen from the camera: **0° points to the right of the image (+x), 90° points up**, and angles increase **counter-clockwise**. The head angle is signed: **positive = CCW** in the image and **negative = CW**.

---

## How it works

Each frame goes through the same pipeline in the live and offline versions. It combines two independent estimates of the fly's orientation, and each one covers the other's weakness:

- **Eye-based (SURF):** the two compound eyes are the most distinctive blob-like features on the fly. They give the direction (front vs. back) and the head angle, but detection can drop out.
- **Body-based (ellipse fit):** fitting an ellipse to the thresholded fly silhouette gives a very stable body axis, but an ellipse cannot tell head from tail (it is ambiguous by 180°).

```mermaid
flowchart TD
    A[Frame] --> B[Contrast adjustment<br/>imadjust]
    B --> C[SURF feature detection<br/>5 strongest points]
    C --> D{"≥ 2 points with<br/>scale > 10?"}
    D -- yes --> E[Eyes = first 2 large-scale points<br/>Head centre = midpoint<br/>Inter-eye distance]
    D -- no --> F[Largest-scale point only<br/>eyes flagged unreliable]
    B --> G[Gaussian blur + threshold<br/>imbinarize]
    G --> H[Select the blob at the image centre<br/>bwselect + spiral search]
    H --> I[regionprops: centroid and<br/>ellipse orientation, ±180° ambiguous]
    E --> J[Heading from centroid → head<br/>vector, 0–360°]
    F --> J
    I --> K{Eyes valid?<br/>Min ≤ distance ≤ Max}
    J --> K
    K -- yes --> L[Flip the ellipse axis toward the head]
    K -- no --> M[Pick the ellipse direction<br/>closest to the previous frame]
    L --> N{"SURF heading and ellipse<br/>agree within 5°?"}
    M --> N
    N -- yes --> O[Body heading = SURF heading]
    N -- no --> P[Body heading = ellipse heading]
    O --> Q[Head angle = eye axis<br/>relative to body axis]
    P --> Q
```

### 1. Eye detection with SURF features

`detectSURFFeatures` finds blob-like keypoints at several scales. The **5 strongest** are kept, and of those, points with **scale > 10** are taken as eyes, because large-scale blob responses on this preparation come almost entirely from the compound eyes.

- **Head centre** = midpoint of the two eye keypoints.
- **Inter-eye distance** is checked against `[MinEyesDist, MaxEyesDist]`. Detections outside that range (for example a leg, a wing edge or a reflection picked up as an "eye") are rejected for that frame.

In the offline workflow the limits come from your two clicks on the first frame:

```matlab
MaxEyesDist = distEyes * 1.09;   % +9 %
MinEyesDist = distEyes * 0.85;   % −15 %
```

The tolerance is wider on the low side because yaw and pitch of the head shorten the inter-eye distance in the image.

### 2. Body segmentation and ellipse fit

1. Contrast-stretch the frame (`imadjust`). In the offline version it is also smoothed with `imgaussfilt(I, 10)` to remove legs and wing texture, giving a cleaner body silhouette.
2. Binarise it with a global threshold (`Threshold = 0.5` by default).
3. Keep **only the connected component under the image centre** (`bwselect`, 8-connectivity), since the tethered fly sits in the middle of the ROI.
   - If the centre pixel happens to fall on background, the offline version moves outward along an **Archimedean spiral** (r = 5θ, up to 25 turns) until it reaches the fly blob. If no blob is found anywhere in the frame, that frame's angles are set to `NaN` (with a warning) and tracking continues.
4. `regionprops` returns the **centroid** and the **orientation** of the best-fitting ellipse.

### 3. Heading from the centroid → head vector

The vector from the body centroid to the head centre gives a direction-aware heading over the full circle (`SURFAng`):

```matlab
SURFAng = mod(atan2d(-(Hy - Cy), Hx - Cx), 360);   % minus sign: image y axis points down
```

### 4. Resolving the 180° ellipse ambiguity

The ellipse orientation is only defined up to ±180°, so the script picks the correct end:

- **Eyes valid:** flip the ellipse axis so it points into the same half-plane as the centroid → head vector.
- **Eyes invalid:** `BlobAngPrevComputation.m` compares both candidate directions (θ and θ + 180°) with the **heading in the previous frame** and keeps the one at the smaller circular distance. This relies on the fly's heading changing little between consecutive frames at 100 fps. When there is no previous heading (the first frame, or right after a frame without the fly), the SURF heading is used as the reference instead.
- **`EyeReliability` flag (offline):** with `1`, a valid eye pair is always trusted to flip the axis. With `0`, the script uses the previous-frame rule even when the eyes look valid. Use `0` for videos where SURF often locks onto non-eye features.

### 5. Fusing the two estimates

```text
if eyes valid AND |SURFAng − BlobAng| < 5° (mod 360):
    heading = SURFAng      # precise, head-anchored
else:
    heading = BlobAng      # stable, ambiguity resolved in step 4
```

The ellipse is the backbone of the estimate. The eye-based angle takes over only when both methods agree, so a single bad SURF detection cannot make the heading jump.

### 6. Start-up sanity check

The previous-frame rule needs a correct starting point. After the first frames (frame **10** offline, frame **3** live), the median `SURFAng` is compared with the median body heading. If they differ by **150–210°**, the track started pointing backwards, so all headings computed so far are flipped by 180°.

### 7. Head angle

When the eye pair is valid, the head angle is the orientation of the **eye-to-eye axis** relative to the line **perpendicular to the body axis**, i.e. the signed rotation (+ CCW / − CW) of the head relative to the thorax:

```matlab
EyeAxisAng = atan2d(-(Ey1 - Ey2), Ex1 - Ex2);
Hangle     = mod(EyeAxisAng - (Bangle + 90) + 90, 180) - 90;   % wrapped to [-90, 90)
```

The eye axis has no front or back (swapping the two eyes gives the same line), which is why the result is wrapped modulo 180°. This makes the head angle independent of which eye SURF reports first and continuous at every body heading. Frames without a valid eye pair get `NaN`, so the head-angle trace only contains confident measurements.

---

## Parameters

| Parameter | Where | Default | What it does |
|---|---|---|---|
| `MaxEyesDist` / `MinEyesDist` | both | from clicks (offline); 85 / 70 px (live) | Accepted inter-eye distance range |
| `Threshold` | both | 0.5 | Global binarisation threshold for the body blob (depends on the rig's lighting and camera; e.g. 0.3 on a darker rig) |
| `EyeReliability` | offline | 1 | 1 = trust valid eye pairs to orient the body; 0 = rely on frame-to-frame continuity |
| `Adjustement` | offline | 0 | 1 = contrast-stretch before SURF (use if no eyes are found on the raw frames) |
| `ImagesPlot` | offline | 1 | 1 = show the tracking while processing (slower); 0 = run headless |
| `ROIPosition`, `AcquisitionFrameRate`, `Gain` | live | `[148 60 420 420]`, 100, 40 | Camera settings |
| `NrFrames` | live | 5000 | Number of frames to acquire and track |

### Tuning tips

- **Heading flips by 180° partway through a video:** the eye limits are probably too loose. Click the eyes more carefully, or set `EyeReliability = 0`.
- **No eyes detected (head angle all `NaN`):** set `Adjustement = 1`, check the focus and lighting, and make sure the eye distance you clicked matches the magnification.
- **Blob includes the tether or background:** raise `Threshold`. **Blob breaks into pieces:** lower it.
- Keep the fly **centred in the ROI**, because the blob search starts at the image centre.

---

## Notes and limitations

- The offline version loads each whole video into memory (`read(VideoReader)`), so long or high-resolution recordings need a lot of RAM.
- The SURF scale cut-off (`Scale > 10`) and the 5-point limit were tuned for the magnification used here. A very different optical setup may need them changed in the code.
- The live loop grabs frames with `getsnapshot`, so its effective tracking rate depends on the processing time per frame and can be lower than the camera frame rate.
- `OMTFlyDetection.m` is the earlier single-file offline prototype (fixed eye limits of 95 / 70 px). New analyses should use `MagnoFlyTracking.m`.

---

## Publications

LMT was used to track flies in:

- Frighetto, G. & Frye, M. A. (2023). Columnar neurons support saccadic bar tracking in *Drosophila*. ***eLife***, 12, e83656. [doi:10.7554/eLife.83656](https://doi.org/10.7554/eLife.83656)
- Frighetto, G. *et al.* (2026). Electrical synapses mediate visual orientation behavior. ***Current Biology***. [doi:10.1016/j.cub.2026.09.060](https://doi.org/10.1016/j.cub.2026.09.060)

If you use LMT in your work, please cite the papers above.

---

## Acknowledgements

The visual stimuli were shown on the [Modular LED Display (G3)](https://reiserlab.org/Modular-LED-Display/G3/) developed by the Reiser Lab.
