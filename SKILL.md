# Application Skills & Functionality Documentation

## Project Overview: Intensity Image Mapper
A specialized Digital Image Processing tool built with Dart and Flutter, designed to analyze, map, and split images into multiple layers based on their density (perceptual luminance). This tool serves as a foundational logic for RIP (Raster Image Processor) systems used in DTF and DTG printing.

---

## Core Technical Skills

### 1. Perceptual Luminance Mapping
The application analyzes images per-pixel using the **Luminance Perceptual Algorithm**:
- **Formula:** `(0.299 * R) + (0.587 * G) + (0.114 * B)`
- **Function:** It translates RGB color data into human-perceived brightness levels (0-255).
- **Purpose:** This enables the engine to distinguish between deep shadows (Density Tinggi) and highlights (Density Rendah).

### 2. Multi-Level Intensity Splitting
The engine can "dissect" a single image into 4 distinct layers:
- **Level 1 (0 - 63):** Deep shadows and high-density areas.
- **Level 2 (64 - 127):** Mid-tones (darker side).
- **Level 3 (128 - 191):** Mid-tones (lighter side).
- **Level 4 (192 - 255):** Highlights and very low-density areas.
Each level is rendered as a standalone image where unwanted pixels are converted to 100% transparency.

### 3. Professional TIFF Encoding
- **Format:** Generates **Lossless TIFF** files.
- **Alpha Channel Support:** Preserves transparency data, which is critical for RIP software to identify where to apply "White Ink Base."
- **Exporting:** Provides individual file saving for each intensity "plate."

### 4. CMYK Ink Simulation (Subtractive Model)
- **Subtractive Logic:** Implements the `BlendMode.multiply` stacking model.
- **Ink Masking:** Simulates how Cyan, Magenta, Yellow, and Black inks absorb light, allowing users to see how specific colors contribute to the final print.

---

## GUI & User Interaction Features

### 1. Interactive Layer Stacking
- **Merged Preview:** Uses a dynamic `Stack` widget to overlay intensity layers in real-time.
- **Visibility Control (Photoshop-style):** Includes "Eye" icons to toggle specific intensity levels, allowing users to visualize the image structure (e.g., seeing only the shadows or only the highlights).

### 2. Multi-Stage Zoom System
- **In-Place Zoom:** Supports pinch-to-zoom and panning directly within the preview container using `InteractiveViewer`.
- **Fullscreen Inspection:** Tap any image to open a high-resolution fullscreen view with up to 10x magnification for detail inspection.

### 3. Real-Time Process Feedback
- **Percentage Tracking:** A linear progress indicator that calculates completion based on the current layer being processed.
- **Status Messaging:** Direct feedback on image decoding, encoding, and save operations.

---

## Relevance to RIP (DTF/DTG Printing)

The logic implemented in this application directly maps to industrial printing requirements:
- **Variable Sized Droplet (VSDT):** Level 1 data can be mapped to large droplets (solid coverage), while Level 4 data can be mapped to fine droplets (smooth gradients).
- **White Base Preparation:** The transparency data provides the exact coordinates for the white under-base in DTF printing.
- **Pre-Press Calibration:** By applying ICC profiles before this mapping logic (recommended workflow), the intensity levels will accurately represent the calibrated ink load of the printer.

---

## Technical Stack
- **Language:** Dart 3.x
- **Framework:** Flutter (Material 3)
- **Core Libraries:**
  - `image`: Low-level pixel manipulation and TIFF/PNG encoding.
  - `file_picker`: OS-native file system interaction.
  - `path`: File name and directory management.
