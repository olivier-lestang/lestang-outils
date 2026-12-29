/* Lot 502: lower-edge angle estimation and robust weighted consensus.
   No OpenCV dependency and no mutation of the source RGB page.
    */
#include "pdf_ocr_deskew.h"

#include <algorithm>
#include <cmath>
#include <limits>
#include <new>

namespace pdfo_deskew {
namespace {

const double kPi = 3.141592653589793238462643383279502884;
const double kEpsilon = 1e-9;

/* Lot 625: fast central search first, then two outer half-ranges. */
const double kCentralMinAngleDeg = -5.0;
const double kCentralMaxAngleDeg = 5.0;
const double kOuterMinAngleDeg = -15.0;
const double kOuterMaxAngleDeg = 15.0;

struct Rect {
  int x = 0;
  int y = 0;
  int w = 0;
  int h = 0;
};

struct EdgePoint {
  int x;
  int y;
};

struct Workspace {
  std::vector<double> projected;
  std::vector<int> histogram;
  std::vector<int> pointBins;
};

struct Peak {
  int center;
  int radius;
  int count;
};

struct LineFit {
  double angleDeg;
  double varianceDeg2;
};

double radians(double degrees) { return degrees * kPi / 180.0; }
double degrees(double radiansValue) { return radiansValue * 180.0 / kPi; }

bool nearlyEqual(double a, double b) {
  const double scale = std::max(1.0, std::max(std::fabs(a), std::fabs(b)));
  return std::fabs(a - b) <= 1e-12 * scale;
}

double medianValue(std::vector<double> values) {
  if (values.empty()) return 0.0;
  std::sort(values.begin(), values.end());
  const std::size_t middle = values.size() / 2;
  if (values.size() % 2 != 0) return values[middle];
  return (values[middle - 1] + values[middle]) * 0.5;
}

bool addSize(std::size_t a, std::size_t b, std::size_t* out) {
  if (a > std::numeric_limits<std::size_t>::max() - b) return false;
  *out = a + b;
  return true;
}

bool multiplySize(std::size_t a, std::size_t b, std::size_t* out) {
  if (a != 0 && b > std::numeric_limits<std::size_t>::max() / a) {
    return false;
  }
  *out = a * b;
  return true;
}

int clampInt(int value, int low, int high) {
  return value < low ? low : (value > high ? high : value);
}

unsigned char luminance(const unsigned char* rgb) {
  const unsigned int r = rgb[0];
  const unsigned int g = rgb[1];
  const unsigned int b = rgb[2];
  return static_cast<unsigned char>((77u * r + 150u * g + 29u * b + 128u) >> 8);
}

double sourceLuminance(const unsigned char* rgb, int width, int height,
                       int stride, int x, int y) {
  if (x < 0 || y < 0 || x >= width || y >= height) return 255.0;
  return luminance(rgb + static_cast<std::size_t>(y) * stride +
                   static_cast<std::size_t>(x) * 3);
}

double sampleLuminance(const unsigned char* rgb, int width, int height,
                       int stride, double x, double y) {
  const int x0 = static_cast<int>(std::floor(x));
  const int y0 = static_cast<int>(std::floor(y));
  const double fx = x - x0;
  const double fy = y - y0;
  const double top = sourceLuminance(rgb, width, height, stride, x0, y0) *
                         (1.0 - fx) +
                     sourceLuminance(rgb, width, height, stride, x0 + 1, y0) * fx;
  const double bottom =
      sourceLuminance(rgb, width, height, stride, x0, y0 + 1) * (1.0 - fx) +
      sourceLuminance(rgb, width, height, stride, x0 + 1, y0 + 1) * fx;
  return top * (1.0 - fy) + bottom * fy;
}

Rect zoneRect(int analysisWidth, int analysisHeight, double margin, int row,
              int column) {
  const int mx = static_cast<int>(std::floor(analysisWidth * margin));
  const int my = static_cast<int>(std::floor(analysisHeight * margin));
  const int x0 = mx;
  const int y0 = my;
  const int contentW = analysisWidth - 2 * mx;
  const int contentH = analysisHeight - 2 * my;
  Rect rect;
  rect.x = x0 + contentW * column / 2;
  rect.y = y0 + contentH * row / 3;
  const int x1 = x0 + contentW * (column + 1) / 2;
  const int y1 = y0 + contentH * (row + 1) / 3;
  rect.w = x1 - rect.x;
  rect.h = y1 - rect.y;
  return rect;
}

bool gridAngles(double minAngle, double maxAngle, double step,
                std::vector<double>* angles) {
  angles->clear();
  const double span = maxAngle - minAngle;
  if (!(span > 0.0) || !(step > 0.0)) return false;
  const double intervals = std::ceil(span / step - kEpsilon);
  if (!std::isfinite(intervals) || intervals < 0.0 || intervals > 200.0) {
    return false;
  }
  const int count = static_cast<int>(intervals);
  for (int i = 0; i <= count; ++i) {
    const double angle = std::min(maxAngle, minAngle + i * step);
    if (angles->empty() || !nearlyEqual(angles->back(), angle)) {
      angles->push_back(angle);
    }
  }
  if (angles->empty() || angles->back() < maxAngle - kEpsilon) {
    angles->push_back(maxAngle);
  }
  return angles->size() >= 2 && angles->size() <= 201;
}

bool buildHistogram(const std::vector<EdgePoint>& points, double angleDeg,
                    std::size_t maxBins, Workspace* workspace) {
  const double angle = radians(angleDeg);
  const double cosine = std::cos(angle);
  const double sine = std::sin(angle);
  const std::size_t count = points.size();
  workspace->projected.resize(count);
  double minimum = std::numeric_limits<double>::infinity();
  double maximum = -std::numeric_limits<double>::infinity();
  for (std::size_t i = 0; i < count; ++i) {
    const double value = points[i].y * cosine - points[i].x * sine;
    workspace->projected[i] = value;
    minimum = std::min(minimum, value);
    maximum = std::max(maximum, value);
  }
  if (count == 0 || !std::isfinite(minimum) || !std::isfinite(maximum)) {
    return false;
  }
  const double span = maximum - minimum;
  const double binsNeeded = std::ceil(span) + 3.0;
  if (!std::isfinite(binsNeeded) || binsNeeded < 1.0 ||
      binsNeeded > static_cast<double>(maxBins)) {
    return false;
  }
  const std::size_t bins = static_cast<std::size_t>(binsNeeded);
  workspace->histogram.assign(bins, 0);
  workspace->pointBins.resize(count);
  for (std::size_t i = 0; i < count; ++i) {
    int bin = static_cast<int>(std::floor(workspace->projected[i] - minimum + 0.5));
    bin = clampInt(bin, 0, static_cast<int>(bins) - 1);
    workspace->pointBins[i] = bin;
    ++workspace->histogram[static_cast<std::size_t>(bin)];
  }
  return true;
}

bool scoreAngle(const std::vector<EdgePoint>& points, double angleDeg,
                std::size_t maxBins, Workspace* workspace, double* score) {
  if (!buildHistogram(points, angleDeg, maxBins, workspace)) return false;
  double value = 0.0;
  for (std::size_t i = 0; i < workspace->histogram.size(); ++i) {
    const double count = workspace->histogram[i];
    value += count * count;
  }
  *score = value;
  return std::isfinite(value) && value > 0.0;
}

void considerAngle(double angle, double score, double* bestAngle,
                   double* bestScore) {
  if (score > *bestScore ||
      (nearlyEqual(score, *bestScore) &&
       std::fabs(angle) < std::fabs(*bestAngle))) {
    *bestAngle = angle;
    *bestScore = score;
  }
}

std::vector<Peak> findPeaks(const Workspace& workspace) {
  std::vector<Peak> peaks;
  const std::vector<int>& histogram = workspace.histogram;
  const std::size_t bins = histogram.size();
  if (bins == 0 || workspace.pointBins.empty()) return peaks;
  const double expected = static_cast<double>(workspace.pointBins.size()) /
                          static_cast<double>(bins);
  /* A Poisson-style noise floor: a peak must stand above the mean bin
     population by three standard deviations, with a two-pixel minimum. */
  const double threshold =
      std::max(2.0, expected + 3.0 * std::sqrt(expected + 1.0));
  std::size_t bin = 0;
  while (bin < bins) {
    if (histogram[bin] < threshold) {
      ++bin;
      continue;
    }
    const std::size_t start = bin;
    while (bin + 1 < bins && histogram[bin + 1] == histogram[start]) ++bin;
    const std::size_t end = bin;
    const bool leftOk = start == 0 || histogram[start - 1] < histogram[start];
    const bool rightOk = end + 1 == bins || histogram[end + 1] < histogram[end];
    if (leftOk && rightOk) {
      Peak peak;
      peak.center = static_cast<int>((start + end) / 2);
      peak.radius = static_cast<int>((end - start) / 2) + 1;
      peak.count = histogram[start];
      if (!peaks.empty() && peak.center - peaks.back().center <= 2) {
        const int previousRadius = peaks.back().radius;
        if (peak.count > peaks.back().count) peaks.back() = peak;
        peaks.back().radius = std::max(previousRadius, peak.radius);
      } else {
        peaks.push_back(peak);
      }
    }
    ++bin;
  }
  return peaks;
}

bool fitPeak(const std::vector<EdgePoint>& points, const Workspace& workspace,
             const Peak& peak, double bestAngle, double fineStep,
             LineFit* line) {
  int count = 0;
  double sumX = 0.0;
  double sumY = 0.0;
  for (std::size_t i = 0; i < points.size(); ++i) {
    if (std::abs(workspace.pointBins[i] - peak.center) > peak.radius + 1) {
      continue;
    }
    ++count;
    sumX += points[i].x;
    sumY += points[i].y;
  }
  if (count < 3) return false;
  const double meanX = sumX / count;
  const double meanY = sumY / count;
  double sxx = 0.0;
  double sxy = 0.0;
  for (std::size_t i = 0; i < points.size(); ++i) {
    if (std::abs(workspace.pointBins[i] - peak.center) > peak.radius + 1) {
      continue;
    }
    const double dx = points[i].x - meanX;
    sxx += dx * dx;
    sxy += dx * (points[i].y - meanY);
  }
  if (!(sxx > 1e-6)) return false;
  const double slope = sxy / sxx;
  const double intercept = meanY - slope * meanX;
  double residual = 0.0;
  for (std::size_t i = 0; i < points.size(); ++i) {
    if (std::abs(workspace.pointBins[i] - peak.center) > peak.radius + 1) {
      continue;
    }
    const double error = points[i].y - (slope * points[i].x + intercept);
    residual += error * error;
  }
  const double slopeVariance = residual / static_cast<double>(count - 2) / sxx;
  const double derivative = 1.0 + slope * slope;
  const double angle = degrees(std::atan(slope));
  const double variance =
      slopeVariance / (derivative * derivative) * (180.0 / kPi) * (180.0 / kPi);
  if (!std::isfinite(angle) || !std::isfinite(variance) || variance < 0.0 ||
      std::sqrt(variance) > fineStep ||
      std::fabs(angle - bestAngle) > 2.0 * fineStep + kEpsilon) {
    return false;
  }
  line->angleDeg = angle;
  line->varianceDeg2 = variance;
  return true;
}

bool estimateZone(const std::vector<EdgePoint>& points,
                  const Options& options, std::size_t maxBins,
                  Workspace* workspace, Zone* zone, int* evaluations,
                  bool minBoundaryIsLimit, bool maxBoundaryIsLimit,
                  bool* outOfRange, bool* unstable) {
  if (points.size() < 3) return true;
  std::vector<double> coarse;
  if (!gridAngles(options.minAngleDeg, options.maxAngleDeg,
                  options.coarseStepDeg, &coarse)) {
    return false;
  }
  double bestCoarse = 0.0;
  double bestCoarseScore = -1.0;
  for (std::size_t i = 0; i < coarse.size(); ++i) {
    double score = 0.0;
    if (!scoreAngle(points, coarse[i], maxBins, workspace, &score)) return false;
    ++(*evaluations);
    considerAngle(coarse[i], score, &bestCoarse, &bestCoarseScore);
  }
  const bool coarseAtMin = nearlyEqual(bestCoarse, options.minAngleDeg);
  const bool coarseAtMax = nearlyEqual(bestCoarse, options.maxAngleDeg);
  if ((coarseAtMin && minBoundaryIsLimit) ||
      (coarseAtMax && maxBoundaryIsLimit)) {
    *outOfRange = true;
    zone->score = bestCoarseScore;
    return true;
  }

  const double fineMin =
      std::max(options.minAngleDeg, bestCoarse - options.coarseStepDeg);
  const double fineMax =
      std::min(options.maxAngleDeg, bestCoarse + options.coarseStepDeg);
  std::vector<double> fine;
  if (!gridAngles(fineMin, fineMax, options.fineStepDeg, &fine)) return false;
  double bestFine = bestCoarse;
  double bestFineScore = bestCoarseScore;
  for (std::size_t i = 0; i < fine.size(); ++i) {
    double score = 0.0;
    if (!scoreAngle(points, fine[i], maxBins, workspace, &score)) return false;
    ++(*evaluations);
    considerAngle(fine[i], score, &bestFine, &bestFineScore);
  }
  if ((nearlyEqual(bestFine, fineMin) && !nearlyEqual(fineMin, bestCoarse)) ||
      (nearlyEqual(bestFine, fineMax) && !nearlyEqual(fineMax, bestCoarse))) {
    *unstable = true;
    zone->score = bestFineScore;
    return true;
  }
  const bool fineAtMin = nearlyEqual(bestFine, options.minAngleDeg);
  const bool fineAtMax = nearlyEqual(bestFine, options.maxAngleDeg);
  if ((fineAtMin && minBoundaryIsLimit) ||
      (fineAtMax && maxBoundaryIsLimit)) {
    *outOfRange = true;
    zone->score = bestFineScore;
    return true;
  }

  if (!buildHistogram(points, bestFine, maxBins, workspace)) return false;
  const std::vector<Peak> peaks = findPeaks(*workspace);
  std::vector<LineFit> lines;
  for (std::size_t i = 0; i < peaks.size(); ++i) {
    LineFit line;
    if (fitPeak(points, *workspace, peaks[i], bestFine, options.fineStepDeg,
                &line)) {
      lines.push_back(line);
    }
  }
  zone->score = bestFineScore;
  if (lines.empty()) return true;

  /* A single bad line must not pull a whole zone away from the page.
     Start with the median, estimate MAD, and keep a strict majority of
     line angles around it. The tolerance has a 2*fineStep floor and a
     coarseStep ceiling: a large MAD must not turn two conflicting
     clusters into one accepted average. */
  std::vector<double> lineAngles;
  lineAngles.reserve(lines.size());
  for (std::size_t i = 0; i < lines.size(); ++i) {
    lineAngles.push_back(lines[i].angleDeg);
  }
  const double median = medianValue(lineAngles);
  std::vector<double> absoluteDeviations;
  absoluteDeviations.reserve(lines.size());
  for (std::size_t i = 0; i < lines.size(); ++i) {
    absoluteDeviations.push_back(std::fabs(lines[i].angleDeg - median));
  }
  const double mad = medianValue(absoluteDeviations);
  const double robustSigma = 1.4826 * mad;
  const double tolerance = std::min(
      options.coarseStepDeg,
      std::max(2.0 * options.fineStepDeg, 3.0 * robustSigma));
  std::vector<double> inlierAngles;
  inlierAngles.reserve(lines.size());
  for (std::size_t i = 0; i < lines.size(); ++i) {
    if (std::fabs(lines[i].angleDeg - median) <= tolerance + kEpsilon) {
      inlierAngles.push_back(lines[i].angleDeg);
    }
  }
  const std::size_t strictMajority = lines.size() / 2 + 1;
  if (inlierAngles.size() < strictMajority) {
    *unstable = true;
    return true;
  }

  /* Every retained independent line counts once. Raw bottom-edge pixel
     votes decide where to look, but do not give a long table line six
     times the weight of a short text line in the page consensus. */
  double mean = 0.0;
  for (std::size_t i = 0; i < inlierAngles.size(); ++i) {
    mean += inlierAngles[i];
  }
  mean /= static_cast<double>(inlierAngles.size());
  double sampleVariance = 0.0;
  if (inlierAngles.size() > 1) {
    for (std::size_t i = 0; i < inlierAngles.size(); ++i) {
      const double delta = inlierAngles[i] - mean;
      sampleVariance += delta * delta;
    }
    sampleVariance /= static_cast<double>(inlierAngles.size() - 1);
  }
  const double quantizationVariance =
      options.fineStepDeg * options.fineStepDeg / 12.0;
  const double zoneVariance =
      (sampleVariance + quantizationVariance) /
      static_cast<double>(inlierAngles.size());
  if (!(zoneVariance > 0.0) || !std::isfinite(zoneVariance)) return false;
  zone->valid = 1;
  zone->lineCount = static_cast<int>(lines.size());
  zone->angleDeg = mean;
  zone->varianceDeg2 = zoneVariance;
  zone->weight = 1.0 / zoneVariance;
  return true;
}

double weightedMean(const std::vector<int>& members, const Zone* zones,
                    double* weightSum, double* weightedVariance) {
  double weight = 0.0;
  double mean = 0.0;
  for (std::size_t i = 0; i < members.size(); ++i) {
    const Zone& zone = zones[members[i]];
    weight += zone.weight;
    mean += zone.angleDeg * zone.weight;
  }
  if (!(weight > 0.0)) {
    *weightSum = 0.0;
    *weightedVariance = 0.0;
    return 0.0;
  }
  mean /= weight;
  double variance = 0.0;
  for (std::size_t i = 0; i < members.size(); ++i) {
    const Zone& zone = zones[members[i]];
    const double delta = zone.angleDeg - mean;
    variance += zone.weight * delta * delta;
  }
  *weightSum = weight;
  *weightedVariance = variance / weight;
  return mean;
}

struct Candidate {
  bool present = false;
  std::vector<int> members;
  double weight = 0.0;
  double mean = 0.0;
  double variance = 0.0;
  int coverage = 0;
};

bool betterCandidate(const Candidate& candidate, const Candidate& current) {
  if (!current.present) return true;
  if (!nearlyEqual(candidate.weight, current.weight)) {
    return candidate.weight > current.weight;
  }
  if (candidate.coverage != current.coverage) {
    return candidate.coverage > current.coverage;
  }
  if (!nearlyEqual(candidate.variance, current.variance)) {
    return candidate.variance < current.variance;
  }
  if (candidate.members.size() != current.members.size()) {
    return candidate.members.size() > current.members.size();
  }
  return std::fabs(candidate.mean) < std::fabs(current.mean);
}

bool spatialGradient(const Candidate& candidate, const Zone* zones,
                     double fineStep) {
  std::vector<int> columns[2];
  std::vector<int> rows[3];
  for (std::size_t i = 0; i < candidate.members.size(); ++i) {
    const int index = candidate.members[i];
    columns[zones[index].column].push_back(index);
    rows[zones[index].row].push_back(index);
  }
  for (int axis = 0; axis < 2; ++axis) {
    const int groupCount = axis == 0 ? 2 : 3;
    for (int left = 0; left < groupCount; ++left) {
      for (int right = left + 1; right < groupCount; ++right) {
        const std::vector<int>& a = axis == 0 ? columns[left] : rows[left];
        const std::vector<int>& b = axis == 0 ? columns[right] : rows[right];
        /* One isolated estimate on each side is not a measured gradient. */
        if (a.size() < 2 || b.size() < 2) continue;
        double weightA = 0.0;
        double weightB = 0.0;
        double varianceA = 0.0;
        double varianceB = 0.0;
        const double meanA = weightedMean(a, zones, &weightA, &varianceA);
        const double meanB = weightedMean(b, zones, &weightB, &varianceB);
        if (!(weightA > 0.0) || !(weightB > 0.0)) continue;
        const double sigmaDelta = std::sqrt(1.0 / weightA + 1.0 / weightB);
        const double threshold = std::max(fineStep, 2.0 * sigmaDelta);
        if (std::fabs(meanA - meanB) > threshold + kEpsilon) return true;
      }
    }
  }
  return false;
}

double meanEstimateScore(const Estimate& estimate) {
  double sum = 0.0;
  int count = 0;
  for (int i = 0; i < kZoneCount; ++i) {
    if (estimate.zones[i].valid == 1) {
      sum += estimate.zones[i].score;
      ++count;
    }
  }
  return count == 0 ? -1.0 : sum / count;
}

bool betterEstimate(const Estimate& candidate, const Estimate& current) {
  /* A shared +/-5 degree boundary can be reached from either outer
     range. Prefer the candidate whose actual ink alignment scored best. */
  const double candidateScore = meanEstimateScore(candidate);
  const double currentScore = meanEstimateScore(current);
  if (!nearlyEqual(candidateScore, currentScore)) {
    return candidateScore > currentScore;
  }
  if (candidate.inlierZones != current.inlierZones) {
    return candidate.inlierZones > current.inlierZones;
  }
  if (!nearlyEqual(candidate.inlierWeightRatio, current.inlierWeightRatio)) {
    return candidate.inlierWeightRatio > current.inlierWeightRatio;
  }
  if (!nearlyEqual(candidate.dispersionDeg, current.dispersionDeg)) {
    return candidate.dispersionDeg < current.dispersionDeg;
  }
  if (candidate.validZones != current.validZones) {
    return candidate.validZones > current.validZones;
  }
  return std::fabs(candidate.angleDeg) < std::fabs(current.angleDeg);
}

/* Reuse the grayscale-derived edge points for every search stage. */
bool estimateFromPoints(const std::vector<EdgePoint>* points,
                        const Options& options, std::size_t maxBins,
                        Workspace* workspace, int analysisWidth,
                        int analysisHeight, bool minBoundaryIsLimit,
                        bool maxBoundaryIsLimit, Estimate* out) {
  if (!points || !workspace || !out) return false;
  *out = Estimate();
  for (int row = 0; row < 3; ++row) {
    for (int column = 0; column < 2; ++column) {
      Zone& zone = out->zones[row * 2 + column];
      zone.row = row;
      zone.column = column;
    }
  }
  out->analysisWidth = analysisWidth;
  out->analysisHeight = analysisHeight;
  bool outOfRange = false;
  bool unstable = false;
  for (int i = 0; i < kZoneCount; ++i) {
    if (!estimateZone(points[i], options, maxBins, workspace, &out->zones[i],
                      &out->angleEvaluations, minBoundaryIsLimit,
                      maxBoundaryIsLimit, &outOfRange, &unstable)) {
      return false;
    }
  }
  for (int i = 0; i < kZoneCount; ++i) {
    if (out->zones[i].valid == 1) ++out->validZones;
  }
  if (outOfRange) {
    out->status = PDFO_DESKEW_ANGLE_OUT_OF_RANGE;
    return true;
  }
  if (unstable) {
    out->status = PDFO_DESKEW_UNSTABLE_ESTIMATE;
    return true;
  }
  Estimate combined;
  const int status = consensus(out->zones, kZoneCount, options, &combined);
  combined.analysisWidth = analysisWidth;
  combined.analysisHeight = analysisHeight;
  combined.angleEvaluations = out->angleEvaluations;
  combined.status = status;
  *out = combined;
  return true;
}

}  // namespace

double roundDegrees(double value) {
  if (!std::isfinite(value)) return value;
  const double rounded = std::round(value * 100.0) / 100.0;
  return rounded == 0.0 ? 0.0 : rounded;
}

Options defaultOptions() { return Options(); }

bool validOptions(const Options& options) {
  if (!std::isfinite(options.minAngleDeg) ||
      !std::isfinite(options.maxAngleDeg) ||
      !std::isfinite(options.coarseStepDeg) ||
      !std::isfinite(options.fineStepDeg) ||
      !std::isfinite(options.marginFraction) ||
      !std::isfinite(options.consensusToleranceDeg) ||
      !std::isfinite(options.correctionDeadbandDeg)) {
    return false;
  }
  if (options.minAngleDeg <= -89.0 || options.maxAngleDeg >= 89.0 ||
      options.minAngleDeg >= options.maxAngleDeg ||
      options.coarseStepDeg <= 0.0 || options.fineStepDeg <= 0.0 ||
      options.fineStepDeg > options.coarseStepDeg ||
      options.marginFraction < 0.0 || options.marginFraction >= 0.45 ||
      options.consensusToleranceDeg < 0.0 ||
      options.correctionDeadbandDeg < 0.0 ||
      options.correctionDeadbandDeg >= 89.0 ||
      options.luminanceThreshold < 0 || options.luminanceThreshold > 255 ||
      options.analysisMaxSide < 64 || options.minInlierZones < 2 ||
      options.minInlierZones > kZoneCount || options.maxAnalysisBytes == 0) {
    return false;
  }
  if (options.consensusToleranceDeg > 0.0 &&
      options.consensusToleranceDeg < options.fineStepDeg) {
    return false;
  }
  std::vector<double> grid;
  if (!gridAngles(options.minAngleDeg, options.maxAngleDeg,
                  options.coarseStepDeg, &grid)) {
    return false;
  }
  const double fineSpan = 2.0 * options.coarseStepDeg;
  if (!gridAngles(-fineSpan / 2.0, fineSpan / 2.0, options.fineStepDeg,
                  &grid)) {
    return false;
  }
  return true;
}

int consensus(const Zone* zones, int zoneCount, const Options& options,
              Estimate* out) {
  if (!zones || !out || zoneCount != kZoneCount || !validOptions(options)) {
    return PDFO_DESKEW_INVALID_ARGUMENT;
  }
  Estimate result;
  for (int i = 0; i < kZoneCount; ++i) {
    result.zones[i] = zones[i];
    result.zones[i].inlier = 0;
    if (result.zones[i].valid && result.zones[i].varianceDeg2 > 0.0 &&
        std::isfinite(result.zones[i].varianceDeg2)) {
      result.zones[i].weight = 1.0 / result.zones[i].varianceDeg2;
    } else {
      result.zones[i].weight = 0.0;
    }
  }
  std::vector<int> valid;
  double totalWeight = 0.0;
  for (int i = 0; i < kZoneCount; ++i) {
    const Zone& zone = result.zones[i];
    if (zone.valid == 1 && zone.weight > 0.0 &&
        std::isfinite(zone.angleDeg) && std::isfinite(zone.weight) &&
        zone.row >= 0 && zone.row < 3 && zone.column >= 0 && zone.column < 2) {
      valid.push_back(i);
      totalWeight += zone.weight;
    } else {
      result.zones[i].valid = 0;
      result.zones[i].weight = 0.0;
    }
  }
  result.validZones = static_cast<int>(valid.size());
  if (valid.size() < static_cast<std::size_t>(options.minInlierZones)) {
    result.status = PDFO_DESKEW_INSUFFICIENT_EVIDENCE;
    *out = result;
    return result.status;
  }
  std::sort(valid.begin(), valid.end(), [&](int a, int b) {
    if (!nearlyEqual(result.zones[a].angleDeg, result.zones[b].angleDeg)) {
      return result.zones[a].angleDeg < result.zones[b].angleDeg;
    }
    return a < b;
  });
  const double tolerance = options.consensusToleranceDeg > 0.0
                               ? options.consensusToleranceDeg
                               : 2.0 * options.fineStepDeg;
  Candidate best;
  for (std::size_t start = 0; start < valid.size(); ++start) {
    std::size_t end = start;
    while (end < valid.size() &&
           result.zones[valid[end]].angleDeg -
                   result.zones[valid[start]].angleDeg <=
               tolerance + kEpsilon) {
      ++end;
    }
    if (end - start < static_cast<std::size_t>(options.minInlierZones)) {
      continue;
    }
    Candidate candidate;
    candidate.present = true;
    int rowMask = 0;
    int columnMask = 0;
    for (std::size_t i = start; i < end; ++i) {
      const int index = valid[i];
      candidate.members.push_back(index);
      rowMask |= 1 << result.zones[index].row;
      columnMask |= 1 << result.zones[index].column;
    }
    candidate.mean =
        weightedMean(candidate.members, result.zones, &candidate.weight,
                     &candidate.variance);
    int rowCount = 0;
    int columnCount = 0;
    for (int row = 0; row < 3; ++row) {
      if (rowMask & (1 << row)) ++rowCount;
    }
    for (int column = 0; column < 2; ++column) {
      if (columnMask & (1 << column)) ++columnCount;
    }
    candidate.coverage = rowCount * columnCount;
    if (betterCandidate(candidate, best)) best = candidate;
  }
  if (!best.present) {
    result.status = PDFO_DESKEW_CONFLICTING_ZONES;
    *out = result;
    return result.status;
  }
  result.inlierZones = static_cast<int>(best.members.size());
  result.inlierWeightRatio = best.weight / totalWeight;
  for (std::size_t i = 0; i < best.members.size(); ++i) {
    result.zones[best.members[i]].inlier = 1;
  }
  if (best.weight * 2.0 <= totalWeight) {
    result.status = PDFO_DESKEW_CONFLICTING_ZONES;
    *out = result;
    return result.status;
  }

  result.angleDeg = roundDegrees(best.mean);
  result.correctionDeg = -result.angleDeg;
  result.varianceDeg2 = 1.0 / best.weight;
  result.dispersionDeg = std::sqrt(std::max(0.0, best.variance));
  if (spatialGradient(best, result.zones, options.fineStepDeg)) {
    result.status = PDFO_DESKEW_SPATIAL_GRADIENT;
    result.correctionDeg = 0.0;
    *out = result;
    return result.status;
  }
  result.status = PDFO_DESKEW_OK;
  /* The deadband is inclusive: +/-0.3 degrees is already aligned. */
  if (std::fabs(result.angleDeg) <= options.correctionDeadbandDeg) {
    result.angleDeg = 0.0;
    result.correctionDeg = 0.0;
  }
  *out = result;
  return result.status;
}

Estimate estimateRgb(const unsigned char* rgb, int width, int height,
                     int stride, const Options& options) {
  Estimate out;
  for (int row = 0; row < 3; ++row) {
    for (int column = 0; column < 2; ++column) {
      Zone& zone = out.zones[row * 2 + column];
      zone.row = row;
      zone.column = column;
    }
  }
  if (!rgb || width <= 0 || height <= 0 ||
      static_cast<long long>(stride) < static_cast<long long>(width) * 3 ||
      !validOptions(options)) {
    out.status = PDFO_DESKEW_INVALID_ARGUMENT;
    return out;
  }
  try {
    const int longest = std::max(width, height);
    const double scale = std::min(
        1.0, static_cast<double>(options.analysisMaxSide) / longest);
    const int analysisWidth =
        std::max(1, static_cast<int>(std::floor(width * scale + 0.5)));
    const int analysisHeight =
        std::max(1, static_cast<int>(std::floor(height * scale + 0.5)));
    out.analysisWidth = analysisWidth;
    out.analysisHeight = analysisHeight;
    std::size_t grayBytes = 0;
    if (!multiplySize(static_cast<std::size_t>(analysisWidth),
                      static_cast<std::size_t>(analysisHeight), &grayBytes)) {
      out.status = PDFO_DESKEW_MEMORY_LIMIT;
      return out;
    }
    Rect rectangles[kZoneCount];
    std::size_t reserves[kZoneCount];
    std::size_t totalReserve = 0;
    std::size_t maxReserve = 0;
    for (int row = 0; row < 3; ++row) {
      for (int column = 0; column < 2; ++column) {
        const int index = row * 2 + column;
        rectangles[index] =
            zoneRect(analysisWidth, analysisHeight, options.marginFraction,
                     row, column);
        const Rect& rect = rectangles[index];
        if (rect.w <= 0 || rect.h <= 1) {
          out.status = PDFO_DESKEW_INSUFFICIENT_EVIDENCE;
          return out;
        }
        std::size_t area = 0;
        if (!multiplySize(static_cast<std::size_t>(rect.w),
                          static_cast<std::size_t>(rect.h), &area)) {
          out.status = PDFO_DESKEW_MEMORY_LIMIT;
          return out;
        }
        reserves[index] = (area + 1) / 2;
        if (!addSize(totalReserve, reserves[index], &totalReserve)) {
          out.status = PDFO_DESKEW_MEMORY_LIMIT;
          return out;
        }
        maxReserve = std::max(maxReserve, reserves[index]);
      }
    }
    const std::size_t maxBins =
        2u * static_cast<std::size_t>(analysisWidth) +
        2u * static_cast<std::size_t>(analysisHeight) + 32u;
    std::size_t budget = grayBytes;
    std::size_t temporary = 0;
    if (!multiplySize(totalReserve, sizeof(EdgePoint), &temporary) ||
        !addSize(budget, temporary, &budget) ||
        !multiplySize(maxReserve, sizeof(double) + sizeof(int), &temporary) ||
        !addSize(budget, temporary, &budget) ||
        !multiplySize(maxBins, sizeof(int) + sizeof(Peak) + sizeof(LineFit),
                      &temporary) ||
        !addSize(budget, temporary, &budget) || budget > options.maxAnalysisBytes) {
      out.status = PDFO_DESKEW_MEMORY_LIMIT;
      return out;
    }

    std::vector<unsigned char> gray(grayBytes);
    for (int y = 0; y < analysisHeight; ++y) {
      for (int x = 0; x < analysisWidth; ++x) {
        const double sourceX = (x + 0.5) / scale - 0.5;
        const double sourceY = (y + 0.5) / scale - 0.5;
        const double value =
            sampleLuminance(rgb, width, height, stride, sourceX, sourceY);
        gray[static_cast<std::size_t>(y) * analysisWidth + x] =
            static_cast<unsigned char>(clampInt(static_cast<int>(value + 0.5),
                                                0, 255));
      }
    }
    std::vector<EdgePoint> points[kZoneCount];
    for (int i = 0; i < kZoneCount; ++i) points[i].reserve(reserves[i]);
    for (int i = 0; i < kZoneCount; ++i) {
      const Rect& rect = rectangles[i];
      for (int y = rect.y; y < rect.y + rect.h; ++y) {
        if (y < 0 || y + 1 >= analysisHeight) continue;
        for (int x = rect.x; x < rect.x + rect.w; ++x) {
          if (x < 0 || x >= analysisWidth) continue;
          const unsigned char current =
              gray[static_cast<std::size_t>(y) * analysisWidth + x];
          const unsigned char below =
              gray[static_cast<std::size_t>(y + 1) * analysisWidth + x];
          if (current < options.luminanceThreshold &&
              below >= options.luminanceThreshold) {
            EdgePoint point;
            point.x = x;
            point.y = y;
            points[i].push_back(point);
          }
        }
      }
    }

    Workspace workspace;
    workspace.projected.reserve(maxReserve);
    workspace.pointBins.reserve(maxReserve);
    workspace.histogram.reserve(maxBins);

    Estimate central;
    if (!estimateFromPoints(points, options, maxBins, &workspace,
                            analysisWidth, analysisHeight, true, true,
                            &central)) {
      out.status = PDFO_DESKEW_MEMORY_LIMIT;
      out.angleEvaluations = central.angleEvaluations;
      return out;
    }
    const bool isCentralRange =
        nearlyEqual(options.minAngleDeg, kCentralMinAngleDeg) &&
        nearlyEqual(options.maxAngleDeg, kCentralMaxAngleDeg);
    if (!isCentralRange ||
        (central.status != PDFO_DESKEW_ANGLE_OUT_OF_RANGE &&
         central.status != PDFO_DESKEW_UNSTABLE_ESTIMATE)) {
      return central;
    }

    /* The shared +/-5 degree boundary belongs to both outer ranges. Only
       the outer +/-15 degree boundaries are hard limits. */
    Options leftOptions = options;
    leftOptions.minAngleDeg = kOuterMinAngleDeg;
    leftOptions.maxAngleDeg = kCentralMinAngleDeg;
    Estimate left;
    if (!estimateFromPoints(points, leftOptions, maxBins, &workspace,
                            analysisWidth, analysisHeight, true, false,
                            &left)) {
      left.status = PDFO_DESKEW_MEMORY_LIMIT;
      left.angleEvaluations += central.angleEvaluations;
      return left;
    }
    Options rightOptions = options;
    rightOptions.minAngleDeg = kCentralMaxAngleDeg;
    rightOptions.maxAngleDeg = kOuterMaxAngleDeg;
    Estimate right;
    if (!estimateFromPoints(points, rightOptions, maxBins, &workspace,
                            analysisWidth, analysisHeight, false, true,
                            &right)) {
      right.status = PDFO_DESKEW_MEMORY_LIMIT;
      right.angleEvaluations += central.angleEvaluations + left.angleEvaluations;
      return right;
    }

    Estimate selected = central;
    bool haveOuter = false;
    if (left.status == PDFO_DESKEW_OK) {
      selected = left;
      haveOuter = true;
    }
    if (right.status == PDFO_DESKEW_OK &&
        (!haveOuter || betterEstimate(right, selected))) {
      selected = right;
      haveOuter = true;
    }
    selected.angleEvaluations =
        central.angleEvaluations + left.angleEvaluations + right.angleEvaluations;
    return selected;
  } catch (const std::bad_alloc&) {
    out.status = PDFO_DESKEW_MEMORY_LIMIT;
    return out;
  } catch (...) {
    out.status = PDFO_DESKEW_INTERNAL_ERROR;
    return out;
  }
}

}  // namespace pdfo_deskew
