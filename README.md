# lixel-dxf-converter 
Lixel Survey Tools — DXF & GSI Converter

Version 2.2 | Browser-based | Offline | Free

A lightweight, browser-based toolkit designed for land surveyors, geospatial professionals, CAD operators and engineers working with Lixel Studio, Leica surveying instruments and AutoCAD.

The toolkit simplifies everyday surveying workflows by converting, repairing and preparing survey data without requiring additional software, server-side processing or programming knowledge.

Live Application

Open Lixel Survey Tools

Main Features

Tool	Description
DXF → AutoCAD	Repair DXF files and improve AutoCAD compatibility
Points → DXF (M1502)	Convert survey points into editable M1502 blocks
Points → DXF (TEXT)	Generate elevation labels as standard AutoCAD TEXT entities
GSI → Lixel GCP	Convert Leica GSI files into Lixel Studio ground control point files
AutoCAD Scripts	Download individual AutoLISP scripts with usage instructions

1. DXF to AutoCAD Converter

Lixel Studio and other surveying applications may produce DXF files that cannot be opened correctly in AutoCAD.

This tool provides options for repairing and converting these files.

Features

* ASCII DXF file analysis.
* Drawing structure validation.
* Drawing extents correction (EXTMIN / EXTMAX).
* AutoCAD 2000 DXF conversion.
* Preservation of original coordinates.
* Support for common drawing entities.
* Layer preservation.
* Multiple-file processing.
* Drawing statistics and compatibility warnings.

Supported DXF entities

* LINE
* TEXT
* MTEXT
* POINT
* CIRCLE
* ARC
* POLYLINE
* LWPOLYLINE
* VERTEX
* SOLID
* TRACE
* 3DFACE

The original DXF repair mode is recommended when the drawing contains entities that require preservation beyond the compatibility converter’s supported entity set.

2. Survey Points to DXF

Convert survey points and elevation data exported from Lixel Studio or other surveying software into AutoCAD-compatible DXF drawings.

Supported input formats

* TXT
* CSV
* TSV
* XYZ
* PTS
* ASC
* DAT

The converter supports automatic column detection and manual column mapping.

Example Lixel Studio input

#offset,193336.107000,674729.706000,37.170000
name,coordX,coordY,coordZ,tag
1,193448.001,674738.898,30.106,
2,193448.594,674740.473,30.138,
3,193461.179,674747.394,30.559,
4,193464.647,674746.904,30.824,

The application automatically identifies point names, Easting, Northing and elevation values.

Output Mode A — Elevation Text

Creates standard AutoCAD TEXT entities containing only the elevation value.

For example:

30.11
30.14
30.56
30.82

Each text entity is inserted at the original X/Y coordinates of its corresponding survey point.

Features:

* Standard editable AutoCAD TEXT entities.
* No blocks.
* No point markers.
* No point numbers.
* Adjustable text height.
* Two or three decimal places.
* Original X/Y coordinate preservation.
* 2D and 3D export modes.

This mode is particularly useful for:

* Topographic surveys.
* Floor elevation plans.
* Building surveys.
* Road and pavement surveys.
* Parking garage surveys.
* Construction measurements.
* As-built drawings.
* Elevation grids.

Output Mode B — M1502 Survey Blocks

Creates individual AutoCAD M1502 block references with editable attributes.

Each block includes:

Attribute	Description
HEIGHT	Visible elevation value
MARK	Additional point information
NAME	Original point name or number

Features:

* Editable block attributes.
* Configurable text height.
* Optional point number visibility.
* Original or sequential point numbering.
* Two or three decimal places.
* 2D and 3D positioning.
* Original elevation stored in extended entity data.
* Dedicated M1502 layer.

The generated M1502 block is intended for survey drawing workflows. Its graphical appearance may differ from proprietary office-specific block libraries.

Coordinate Modes

2D Mode

All generated entities are placed at a specified drawing elevation, usually Z = 0, while their labels display the original measured elevations.

Recommended for conventional 2D survey plans.

3D Mode

Each generated entity is placed at its original X, Y and Z coordinates.

Recommended for three-dimensional survey drawings and spatial data verification.

Offset Handling

Lixel Studio exports may contain an offset definition:

#offset,193336.107000,674729.706000,37.170000

The application detects this information automatically.

By default, the offset is not applied because exported coordinates may already be absolute.

Users can manually enable offset application when working with local coordinates.

Always verify the coordinate system before enabling this option.

3. Leica GSI to Lixel Studio GCP Converter

Convert Leica surveying instrument GSI files into ground control point files compatible with Lixel Studio coordinate transformation workflows.

Supported GSI data

GSI Word Index	Description
11	Point identification
81	Measured point Easting
82	Measured point Northing
83	Measured point elevation
84	Station Easting
85	Station Northing
86	Station elevation

The converter supports text-based GSI8 and GSI16 coordinate records.

Features

* Automatic extraction of point names and coordinates.
* Configurable coordinate scaling.
* Configurable decimal precision.
* Duplicate point detection.
* Natural point-name sorting.
* Station coordinate priority.
* Coordinate discrepancy reporting.
* Manual addition of external control points.
* Replacement of existing points using verified coordinates.
* CSV and TXT export.
* Output preview.

Duplicate Point Handling

Survey points may appear multiple times in a GSI file.

The application generates one output record per unique point name.

When both measured coordinates and station coordinates are available for the same point, station coordinates receive priority.

Users should review coordinate discrepancies before using the resulting control point file.

External Control Points

Additional control points measured using RTK GNSS or other surveying equipment can be entered manually.

Example:

A1 180680.145 647434.147 35.766
A2 180706.918 647480.437 31.407
A3 180702.634 647534.829 29.335

The application compares these coordinates with existing GSI points.

For matching point names, it displays:

* Easting difference (ΔE).
* Northing difference (ΔN).
* Elevation difference (ΔZ).
* Horizontal displacement.

External coordinates replace matching GSI coordinates in the exported file. New point names are added to the final dataset.

Lixel Studio Output Format

The generated file contains no header and uses the following column order:

Point Name,Easting,Northing,Elevation

Example:

A1,180680.145,647434.147,35.766
A2,180706.918,647480.437,31.407
A3,180702.634,647534.829,29.335

Import into Lixel Studio

1. Open Lixel Studio.
2. Navigate to Project Processing.
3. Open Map Fusion.
4. Select Coordinate Transformation.
5. Import the generated CSV or TXT control point file.
6. Select comma as the delimiter if required.
7. Verify point names and coordinates.
8. Perform the coordinate transformation.
9. Review transformation residuals and control point accuracy.

4. AutoCAD Scripts

The AutoCAD Scripts tab lists eight standalone LSP files with ten commands. Each file can be downloaded separately. Load it in AutoCAD with APPLOAD, then enter the command listed in its card.

Files are stored in scripts/autocad/ and are the latest retained source versions. The website does not execute AutoLISP; it only serves the files for download. Test commands in a copy of your DWG first. Windows ActiveX is used by the scripts; AutoCAD for Mac and LT compatibility is not guaranteed.

* DOOR_v5.lsp — DOOR
* FLOORHEIGHT.lsp — FLOORHEIGHT
* HEIGHTOFFSET_v2.lsp — HEIGHTOFFSET
* HROT.lsp — HROT, HROTRESET
* M1502EXPORT_v2.lsp — M1502EXPORT
* M1502TEXT.lsp — M1502TEXT
* MapLettersToLines_v7_preview.lsp — MAPLETTERS7PREVIEW, MAPBLOCKCHECK7
* RotateMarks.lsp — ROTATEMARK

Typical Surveying Workflows

Workflow A — Lixel Studio to AutoCAD

LiDAR / SLAM Scanner
        ↓
Lixel Studio
        ↓
Export DXF
        ↓
Lixel Survey Tools
        ↓
Repair / Convert DXF
        ↓
AutoCAD

Workflow B — Survey Elevation Labels

Lixel Studio
        ↓
Export Survey Points
        ↓
TXT / CSV / XYZ
        ↓
Lixel Survey Tools
        ↓
TEXT or M1502 DXF
        ↓
AutoCAD Drawing

Workflow C — Georeferencing with Leica Control Points

Leica Total Station
        ↓
GSI File
        ↓
Lixel Survey Tools
        ↓
Optional RTK Control Points
        ↓
Lixel GCP CSV / TXT
        ↓
Lixel Studio Coordinate Transformation
        ↓
Georeferenced Point Cloud

Privacy and Data Security

The application processes survey files entirely within the user’s browser.

* No server-side file processing.
* No file uploads to external processing services.
* No account required.
* No database.
* No installation required.
* No external JavaScript dependencies.
* Offline operation after downloading the HTML application.

Survey coordinates, construction drawings and control point information remain on the user’s device during processing.

Technology Stack

* HTML5
* CSS3
* Vanilla JavaScript
* Browser File API
* Blob API
* TextDecoder API
* ASCII DXF generation
* GitHub Pages

The project is intentionally built as a lightweight standalone HTML application, making it easy to distribute, maintain and use offline.

Installation and Usage

Online

Open the application directly through GitHub Pages:

https://rastamonsta064.github.io/lixel-dxf-converter/

Offline

1. Download index.html from this repository.
2. Open the file using a modern web browser. To use the AutoCAD script downloads offline, keep the scripts/autocad/ folder alongside index.html.
3. Select the required conversion tool.
4. Load your survey file.
5. Configure the conversion settings.
6. Download the generated output.

No additional installation is necessary.

Recommended Browsers

* Google Chrome
* Microsoft Edge
* Mozilla Firefox
* Safari

System Requirements

* Windows, macOS or Linux.
* Modern web browser with JavaScript enabled.
* Sufficient memory for processing the selected files.

Project Structure

lixel-dxf-converter/
├── index.html
├── README.md
└── scripts/
    └── autocad/ (eight .lsp files)

The application interface, styles, conversion algorithms and export functionality are contained within a single HTML file.

Development Roadmap

Potential future improvements:

* Batch GSI file processing.
* Advanced duplicate point analysis.
* Survey network discrepancy reports.
* Automatic GSI unit detection.
* Coordinate system validation.
* Configurable DXF layer names.
* Custom AutoCAD block templates.
* Additional survey instrument formats.
* Point filtering and selection.
* Interactive survey point visualization.
* Coordinate transformation utilities.
* Improved quality-control reports.

Version History

v2.2

* Added AutoCAD Scripts: eight individual downloads and command instructions.
* Preserved all previous converters, including circular survey marks and the office Hebrew SHX profile.

v1.8

* Added standard AutoCAD TEXT elevation export.
* Added output selection between TEXT and M1502 blocks.
* Preserved previous DXF repair and GSI conversion functionality.

v1.7

* Added Leica GSI to Lixel Studio GCP conversion.
* Added duplicate point handling.
* Added manual external control point input.
* Added coordinate discrepancy reporting.
* Added CSV and TXT control point export.

v1.6

* Added M1502 survey block generation.
* Added HEIGHT, MARK and NAME attributes.
* Improved survey coordinate preservation.
* Added 2D and 3D block positioning.

Earlier Versions

* Initial DXF repair functionality.
* AutoCAD 2000 compatibility conversion.
* Survey point file parsing.
* Elevation label generation.
* Column mapping and offset handling.

Disclaimer

This application is an independent surveying productivity tool.

It is not officially affiliated with XGRIDS, Lixel Studio, Leica Geosystems or Autodesk.

Although the application includes data validation, users must independently verify generated coordinates, elevations, drawing entities and transformation accuracy before using the results for professional surveying, engineering or construction purposes.

Author

Mikhail Lapshin

Land surveyor and independent software developer.

Developed to solve practical challenges encountered during everyday surveying, terrestrial LiDAR scanning, point cloud processing and CAD drafting.

Feedback and Contributions

Suggestions, bug reports and feature requests are welcome.

Please use the GitHub Issues section to report problems or propose improvements.

⸻

Built for surveyors, by a surveyor.

Less manual work. More time in the field.

