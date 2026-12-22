// YH2AX foci analysis - THRESHOLD SWEEP: repeats the analysis for a range of YH2AX thresholds
// and gives one row per threshold (mean foci count per slice and mean foci area per slice).
// No files are written. You pick ch00 and ch02. Nuclear threshold = automatic Otsu.
// Output: "YH2AX_Sweep" window + tab-separated lines in the Log (paste into Excel).
//
// ---- SETTINGS: edit these numbers, then Run ----
// YH2AX lower threshold goes from sweepStart to sweepEnd in steps of sweepStep.
var sweepStart = 0;
var sweepEnd = 100;
var sweepStep = 10;
// Area filter for foci (um^2 if the image has a scale, pixels if not). areaMax = 0 means no upper limit.
var areaMin = 0.01;
var areaMax = 0;

macro "YH2AX Threshold Sweep" {

    // ----- ch00: nuclear mask -----
    ch00Path = File.openDialog("Select the ch00 nuclear stack");
    if (ch00Path == "")
        exit("No ch00 image selected.");
    open(ch00Path);
    if (nSlices > 1)
        run("Z Project...", "projection=[Sum Slices]");

    setAutoThreshold("Otsu dark");
    getThreshold(nucLower, nucUpper);
    print(getTitle() + "  nuclear lower = " + nucLower);

    setOption("BlackBackground", true);
    run("Convert to Mask");
    run("Dilate");
    run("Fill Holes");
    nuclearMask = getTitle();
    run("Divide...", "value=255");      // mask becomes 0/1
    setMinAndMax(0, 1);

    // ----- ch02: keep only what is inside nuclei -----
    yh2axPath = File.openDialog("Select the ch02 / YH2AX stack");
    if (yh2axPath == "")
        exit("No ch02/YH2AX image selected.");
    open(yh2axPath);
    yh2axStack = getTitle();
    imageName = File.getName(yh2axPath);
    n = nSlices;

    imageCalculator("Multiply create stack", yh2axStack, nuclearMask);
    maskedStack = getTitle();

    bd = bitDepth();
    if (bd == 32)
        fociUpper = 1e30;
    else
        fociUpper = pow(2, bd) - 1;

    areaMaxText = "Infinity";
    if (areaMax > 0)
        areaMaxText = "" + areaMax;

    run("Set Measurements...", "area redirect=None decimal=3");

    Table.create("YH2AX_Sweep");
    print("Image\tNuclear threshold lower\tNuclear threshold upper\tYH2AX threshold lower\tYH2AX threshold upper\tFoci area min\tFoci area max\tSlices analysed\tTotal foci\tMean foci count per slice\tMean foci area per slice");

    row = 0;
    for (t = sweepStart; t <= sweepEnd; t += sweepStep) {
        selectWindow(maskedStack);
        run("Duplicate...", "title=YH2AX_binary duplicate");
        setThreshold(t, fociUpper);
        setOption("BlackBackground", true);
        run("Convert to Mask", "method=Default background=Dark black");

        run("Clear Results");
        run("Analyze Particles...", "size=" + areaMin + "-" + areaMaxText + " display clear stack");

        total = nResults;
        sumArea = 0;
        for (k = 0; k < total; k++)
            sumArea += getResult("Area", k);
        meanCount = total / n;
        meanArea = sumArea / n;

        close("YH2AX_binary");

        Table.set("Image", row, imageName, "YH2AX_Sweep");
        Table.set("Nuclear threshold lower", row, nucLower, "YH2AX_Sweep");
        Table.set("Nuclear threshold upper", row, nucUpper, "YH2AX_Sweep");
        Table.set("YH2AX threshold lower", row, t, "YH2AX_Sweep");
        Table.set("YH2AX threshold upper", row, fociUpper, "YH2AX_Sweep");
        Table.set("Foci area min", row, areaMin, "YH2AX_Sweep");
        Table.set("Foci area max", row, areaMax, "YH2AX_Sweep");
        Table.set("Slices analysed", row, n, "YH2AX_Sweep");
        Table.set("Total foci", row, total, "YH2AX_Sweep");
        Table.set("Mean foci count per slice", row, meanCount, "YH2AX_Sweep");
        Table.set("Mean foci area per slice", row, meanArea, "YH2AX_Sweep");
        Table.update("YH2AX_Sweep");

        print(imageName + "\t" + nucLower + "\t" + nucUpper + "\t" + t + "\t" + fociUpper + "\t"
              + areaMin + "\t" + areaMax + "\t" + n + "\t" + total + "\t" + meanCount + "\t" + meanArea);
        row++;
    }
    run("Clear Results");
    print("DONE: " + row + " thresholds, " + n + " slices.");
}
