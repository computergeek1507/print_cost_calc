/// Effective average volumetric flow rate (mm³/s) used for time estimation.
///
/// The printer's [peakFlowMm3s] is the best-case extrusion rate; real prints
/// average well below it because of travel moves, acceleration, and slower
/// perimeter passes. [efficiencyPercent] scales peak down to that average.
double effectiveFlow(double peakFlowMm3s, double efficiencyPercent) {
  final peak = peakFlowMm3s <= 0 ? 5.0 : peakFlowMm3s;
  final eff = (efficiencyPercent / 100).clamp(0.05, 1.0);
  return peak * eff;
}
