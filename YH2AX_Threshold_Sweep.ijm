// YH2AX foci analysis - THRESHOLD SWEEP: repeats the analysis for a range of YH2AX thresholds
// and gives one row per threshold (mean foci count per slice and mean foci area per slice).
// No files are written. You pick ch00 and ch02. Nuclear threshold = automatic Otsu.
// Output: "Results" (every focus: Area, Mean, Min, Max, IntDen, RawIntDen, with its threshold) + "YH2AX_Sweep" window + tab-separated lines in the Log (paste into Excel).
//
// ---- SETTINGS: edit these numbers, then Run ----
// YH2AX lower threshold goes from sweepStart to sweepEnd in steps of sweepStep.
var sweepStart = 0;
var sweepEnd = 100;
var sweepStep = 10;
// No area filter (every particle counted). Per-focus rows go in "Results", one row per threshold in "YH2AX_Sweep".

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

    run("Set Measurements...",
        "area mean min integrated redirect=[" + yh2axStack + "] decimal=3");
    run("Clear Results");

    Table.create("YH2AX_Sweep");
    print("Image\tNuclear threshold lower\tNuclear threshold upper\tYH2AX threshold lower\tYH2AX threshold upper\tSlices analysed\tTotal foci\tMean foci count per slice\tMean foci area per slice");

    row = 0;
    for (t = sweepStart; t <= sweepEnd; t += sweepStep) {
        selectWindow(maskedStack);
        run("Duplicate...", "title=YH2AX_binary duplicate");
        setThreshold(t, fociUpper);
        setOption("BlackBackground", true);
        run("Convert to Mask", "method=Default background=Dark black");

        first = nResults;
        run("Analyze Particles...", "size=0-Infinity display stack");
        total = nResults - first;
        sumArea = 0;
        for (k = first; k < nResults; k++) {
            sumArea += getResult("Area", k);
            setResult("YH2AX threshold", k, t);
        }
        meanCount = total / n;
        meanArea = sumArea / n;

        close("YH2AX_binary");

        Table.set("Image", row, imageName, "YH2AX_Sweep");
        Table.set("Nuclear threshold lower", row, nucLower, "YH2AX_Sweep");
        Table.set("Nuclear threshold upper", row, nucUpper, "YH2AX_Sweep");
        Table.set("YH2AX threshold lower", row, t, "YH2AX_Sweep");
        Table.set("YH2AX threshold upper", row, fociUpper, "YH2AX_Sweep");
        Table.set("Slices analysed", row, n, "YH2AX_Sweep");
        Table.set("Total foci", row, total, "YH2AX_Sweep");
        Table.set("Mean foci count per slice", row, meanCount, "YH2AX_Sweep");
        Table.set("Mean foci area per slice", row, meanArea, "YH2AX_Sweep");
        Table.update("YH2AX_Sweep");

        print(imageName + "\t" + nucLower + "\t" + nucUpper + "\t" + t + "\t" + fociUpper + "\t"
              + n + "\t" + total + "\t" + meanCount + "\t" + meanArea);
        row++;
    }
    updateResults();
    print("DONE: " + row + " thresholds, " + n + " slices.");
}
