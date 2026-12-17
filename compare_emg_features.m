
%% COMPARE EMG FEATURES: NINAPRO VS SHIMMER
% Two-channel, rest-based multiplicative normalization
%
% NinaPro:
%   Fs = 2000 Hz
%   Channels 1 and 2
%   Label 6 = Fist
%   Label 0 = Rest
%
% Shimmer:
%   Fs = 2048 Hz
%   Channels 1 and 2
%   Label 1 = Fist
%   Label 0 = Rest
%
% Feature order:
%   MAV1 MAV2 RMS1 RMS2 WL1 WL2 ZC1 ZC2 SSC1 SSC2

clear;
clc;
close all;

%% 1. SETUP

scriptFolder = fileparts(mfilename('fullpath'));

ninaproFolder = fullfile(scriptFolder, 'Segmented_Filtered');

% Use the NEW Shimmer recording
shimmerFolder = fullfile(fileparts(scriptFolder), ...
    'Segmented_shimmer_SecondTest');

addpath(fullfile(scriptFolder, 'Feature Extraction'));
addpath(fullfile(scriptFolder, 'Filtering'));

assert(isfolder(ninaproFolder), 'NinaPro folder not found.');
assert(isfolder(shimmerFolder), 'Shimmer folder not found.');

fprintf('Setup complete.\n');
fprintf('NinaPro folder: %s\n', ninaproFolder);
fprintf('Shimmer folder: %s\n\n', shimmerFolder);

%% 2. SETTINGS

Fs_NinaPro = 2000;
Fs_Shimmer = 2048;

Window_Duration = 0.2;

thresholdZC = 0.01;
thresholdSSC = 0.01;

FeatureNames = { ...
    'MAV1','MAV2', ...
    'RMS1','RMS2', ...
    'WL1','WL2', ...
    'ZC1','ZC2', ...
    'SSC1','SSC2'};

numFeatures = 10;

%% 3. LOAD NINAPRO DATA

ninaproFiles = dir(fullfile(ninaproFolder, 'S*', 'M6', '*.mat'));

ninaproActive = {};
ninaproRest = {};

for i = 1:length(ninaproFiles)

    filePath = fullfile(ninaproFiles(i).folder, ...
        ninaproFiles(i).name);

    data = load(filePath);

    if ~isfield(data, 'signal') || ~isfield(data, 'label')
        continue;
    end

    emg = double(data.signal);
    label = data.label;

    if size(emg,2) ~= 2
        error('NinaPro file does not contain two channels: %s', ...
            ninaproFiles(i).name);
    end

    if label == 6

        ninaproActive{end+1} = emg;

    elseif label == 0

        ninaproRest{end+1} = emg;

    end

end

fprintf('NinaPro loading complete.\n');
fprintf('Active segments (fist): %d\n', length(ninaproActive));
fprintf('Rest segments: %d\n\n', length(ninaproRest));

%% 4. LOAD SHIMMER DATA

shimmerFiles = dir(fullfile(shimmerFolder, '**', '*.mat'));

shimmerActive = {};
shimmerRest = {};

shimmerActiveFiles = {};
shimmerRestFiles = {};

for i = 1:length(shimmerFiles)

    filePath = fullfile(shimmerFiles(i).folder, ...
        shimmerFiles(i).name);

    data = load(filePath);

    if ~isfield(data, 'filteredSignal') || ~isfield(data, 'label')
        continue;
    end

    emg = double(data.filteredSignal);
    label = data.label;

    if size(emg,2) ~= 2
        error('Shimmer file does not contain two channels: %s', ...
            shimmerFiles(i).name);
    end

    if label == 1

        shimmerActive{end+1} = emg;
        shimmerActiveFiles{end+1} = shimmerFiles(i).name;

    elseif label == 0

        shimmerRest{end+1} = emg;
        shimmerRestFiles{end+1} = shimmerFiles(i).name;

    end

end

fprintf('Shimmer loading complete.\n');
fprintf('Active segments (fist): %d\n', length(shimmerActive));
fprintf('Rest segments: %d\n\n', length(shimmerRest));

%% 5. WINDOW NINAPRO

ninaproFistWindows = {};
ninaproRestWindows = {};

for i = 1:length(ninaproActive)

    [windows, ~] = Windowing( ...
        ninaproActive{i}, Fs_NinaPro, 6);

    ninaproFistWindows = [ninaproFistWindows; windows];

end

for i = 1:length(ninaproRest)

    [windows, ~] = Windowing( ...
        ninaproRest{i}, Fs_NinaPro, 0);

    ninaproRestWindows = [ninaproRestWindows; windows];

end

%% 6. WINDOW SHIMMER

shimmerFistWindows = {};
shimmerRestWindows = {};

shimmerRestRecordingID = [];

for i = 1:length(shimmerActive)

    [windows, ~] = Windowing( ...
        shimmerActive{i}, Fs_Shimmer, 1);

    shimmerFistWindows = [shimmerFistWindows; windows];

end

for i = 1:length(shimmerRest)

    [windows, ~] = Windowing( ...
        shimmerRest{i}, Fs_Shimmer, 0);

    shimmerRestWindows = [shimmerRestWindows; windows];

    % Extract Rest number from filename
    recordingNumber = regexp(shimmerRestFiles{i}, ...
        'Rest(\d+)\.mat', 'tokens', 'once');

    if isempty(recordingNumber)
        error('Could not identify Shimmer rest recording: %s', ...
            shimmerRestFiles{i});
    end

    recordingID = str2double(recordingNumber{1});

    shimmerRestRecordingID = [shimmerRestRecordingID; ...
        repmat(recordingID, length(windows), 1)];

end

fprintf('\nWindowing complete.\n');
fprintf('NinaPro fist windows: %d\n', length(ninaproFistWindows));
fprintf('NinaPro rest windows: %d\n', length(ninaproRestWindows));
fprintf('Shimmer fist windows: %d\n', length(shimmerFistWindows));
fprintf('Shimmer rest windows: %d\n\n', length(shimmerRestWindows));

%% 7. FEATURE EXTRACTION

ninaproFistFeatures = zeros(length(ninaproFistWindows), numFeatures);
ninaproRestFeatures = zeros(length(ninaproRestWindows), numFeatures);

shimmerFistFeatures = zeros(length(shimmerFistWindows), numFeatures);
shimmerRestFeatures = zeros(length(shimmerRestWindows), numFeatures);

for i = 1:length(ninaproFistWindows)

    ninaproFistFeatures(i,:) = ExtractFeatures( ...
        ninaproFistWindows{i}, thresholdZC, thresholdSSC);

end

for i = 1:length(ninaproRestWindows)

    ninaproRestFeatures(i,:) = ExtractFeatures( ...
        ninaproRestWindows{i}, thresholdZC, thresholdSSC);

end

for i = 1:length(shimmerFistWindows)

    shimmerFistFeatures(i,:) = ExtractFeatures( ...
        shimmerFistWindows{i}, thresholdZC, thresholdSSC);

end

for i = 1:length(shimmerRestWindows)

    shimmerRestFeatures(i,:) = ExtractFeatures( ...
        shimmerRestWindows{i}, thresholdZC, thresholdSSC);

end

% Preserve existing WL scaling
ninaproFistFeatures(:,5:6) = ...
    ninaproFistFeatures(:,5:6) / Window_Duration;

ninaproRestFeatures(:,5:6) = ...
    ninaproRestFeatures(:,5:6) / Window_Duration;

shimmerFistFeatures(:,5:6) = ...
    shimmerFistFeatures(:,5:6) / Window_Duration;

shimmerRestFeatures(:,5:6) = ...
    shimmerRestFeatures(:,5:6) / Window_Duration;

fprintf('Feature extraction complete.\n');
fprintf('NinaPro fist: %d x %d\n', size(ninaproFistFeatures));
fprintf('NinaPro rest: %d x %d\n', size(ninaproRestFeatures));
fprintf('Shimmer fist: %d x %d\n', size(shimmerFistFeatures));
fprintf('Shimmer rest: %d x %d\n\n', size(shimmerRestFeatures));

%% 8. FEATURE STATISTICS

fprintf('========== FEATURE STATISTICS ==========\n');

for k = 1:numFeatures

    fprintf('\n%s\n', FeatureNames{k});

    fprintf('NinaPro Fist: Mean = %.8f, Std = %.8f\n', ...
        mean(ninaproFistFeatures(:,k)), ...
        std(ninaproFistFeatures(:,k)));

    fprintf('NinaPro Rest: Mean = %.8f, Std = %.8f\n', ...
        mean(ninaproRestFeatures(:,k)), ...
        std(ninaproRestFeatures(:,k)));

    fprintf('Shimmer Fist: Mean = %.8f, Std = %.8f\n', ...
        mean(shimmerFistFeatures(:,k)), ...
        std(shimmerFistFeatures(:,k)));

    fprintf('Shimmer Rest: Mean = %.8f, Std = %.8f\n', ...
        mean(shimmerRestFeatures(:,k)), ...
        std(shimmerRestFeatures(:,k)));

end

%% 9. FIST-TO-REST RATIOS

fprintf('\n========== FIST-TO-REST RATIOS ==========\n');

NinaPro_Ratio = mean(ninaproFistFeatures,1) ./ ...
    mean(ninaproRestFeatures,1);

Shimmer_Ratio = mean(shimmerFistFeatures,1) ./ ...
    mean(shimmerRestFeatures,1);

RatioTable = table(FeatureNames', ...
    NinaPro_Ratio', Shimmer_Ratio', ...
    'VariableNames', {'Feature', ...
    'NinaPro_Ratio', 'Shimmer_Ratio'});

disp(RatioTable);

%% 10. ROC AUC

fprintf('\n========== ROC AUC RESULTS ==========\n');

NinaProLabels = [ ...
    ones(size(ninaproFistFeatures,1),1); ...
    zeros(size(ninaproRestFeatures,1),1)];

ShimmerLabels = [ ...
    ones(size(shimmerFistFeatures,1),1); ...
    zeros(size(shimmerRestFeatures,1),1)];

NinaProAllFeatures = [ninaproFistFeatures; ninaproRestFeatures];

ShimmerAllFeatures = [shimmerFistFeatures; shimmerRestFeatures];

NinaPro_AUC = zeros(1,numFeatures);
Shimmer_AUC = zeros(1,numFeatures);

for k = 1:numFeatures

    NinaPro_AUC(k) = calculateAUC( ...
        NinaProLabels, NinaProAllFeatures(:,k));

    Shimmer_AUC(k) = calculateAUC( ...
        ShimmerLabels, ShimmerAllFeatures(:,k));

end

AUCTable = table(FeatureNames', ...
    NinaPro_AUC', Shimmer_AUC', ...
    'VariableNames', {'Feature', 'NinaPro_AUC', 'Shimmer_AUC'});

disp(AUCTable);

%% 11. SHIMMER REST RECORDING SPLIT

fprintf('\n========== SHIMMER RECORDING SPLIT ==========\n');

calibrationIDs = 1:4;
validationIDs = 5:8;

calibrationMask = ismember(shimmerRestRecordingID, calibrationIDs);
validationMask = ismember(shimmerRestRecordingID, validationIDs);

fprintf('Calibration recordings: ');
disp(calibrationIDs);

fprintf('Validation recordings: ');
disp(validationIDs);

fprintf('Calibration rest windows: %d\n', sum(calibrationMask));
fprintf('Validation rest windows: %d\n', sum(validationMask));

if ~any(calibrationMask)
    error('No Shimmer calibration windows found.');
end

if ~any(validationMask)
    error('No Shimmer validation windows found.');
end

%% 12. GENERAL NORMALIZATION

% NinaPro is the reference dataset.
% Shimmer is the target dataset.
%
% MAV, RMS and WL are normalized separately
% for each channel.
%
% ZC and SSC remain unchanged.
%
% As in the previous method, ALL Shimmer resting
% windows are used to calculate the rest reference.

NinaPro_RestMean = mean(ninaproRestFeatures,1);

Shimmer_RestMean = mean(shimmerRestFeatures,1);

% Initialize all factors to 1
ScaleFactors = ones(1,numFeatures);

% Normalize MAV, RMS and WL for both channels
% Feature order:
% MAV1 MAV2 RMS1 RMS2 WL1 WL2 ZC1 ZC2 SSC1 SSC2

normalizationIndices = 1:6;

ScaleFactors(normalizationIndices) = ...
    NinaPro_RestMean(normalizationIndices) ./ ...
    Shimmer_RestMean(normalizationIndices);

% Leave ZC and SSC unchanged
ScaleFactors(7:10) = 1;

% Check for invalid normalization factors
if any(~isfinite(ScaleFactors)) || any(ScaleFactors(1:6) <= 0)
    error('Invalid normalization factors. Check resting feature means.');
end

% Apply normalization to Shimmer
shimmerFistScaled = shimmerFistFeatures .* ScaleFactors;

shimmerRestScaled = shimmerRestFeatures .* ScaleFactors;

% NinaPro remains unchanged
ninaproFistScaled = ninaproFistFeatures;

ninaproRestScaled = ninaproRestFeatures;

Shimmer_RestScaledMean = mean(shimmerRestScaled,1);

%% 13. DISPLAY NORMALIZATION PARAMETERS

ScaleTable = table( ...
    FeatureNames', ...
    NinaPro_RestMean', ...
    Shimmer_RestMean', ...
    ScaleFactors', ...
    'VariableNames', { ...
    'Feature', ...
    'NinaPro_RestMean', ...
    'Shimmer_RestMean', ...
    'ScaleFactor'});

fprintf('\n========== GENERAL NORMALIZATION ==========\n');
disp(ScaleTable);

%% 14. NORMALIZED FEATURE COMPARISON

ComparisonTable = table( ...
    FeatureNames', ...
    mean(ninaproRestScaled,1)', ...
    mean(shimmerRestScaled,1)', ...
    mean(ninaproFistScaled,1)', ...
    mean(shimmerFistScaled,1)', ...
    'VariableNames', { ...
    'Feature', ...
    'NinaPro_Rest', ...
    'Shimmer_Rest', ...
    'NinaPro_Fist', ...
    'Shimmer_Fist'});

fprintf('\n========== NORMALIZED FEATURE COMPARISON ==========\n');
disp(ComparisonTable);

%% 15. NORMALIZED FIST-TO-REST RATIOS

NinaPro_NormalizedRatio = ...
    mean(ninaproFistScaled,1) ./ ...
    mean(ninaproRestScaled,1);

Shimmer_NormalizedRatio = ...
    mean(shimmerFistScaled,1) ./ ...
    mean(shimmerRestScaled,1);

NormalizedRatioTable = table( ...
    FeatureNames', ...
    NinaPro_NormalizedRatio', ...
    Shimmer_NormalizedRatio', ...
    'VariableNames', { ...
    'Feature', ...
    'NinaPro_Ratio', ...
    'Shimmer_Ratio'});

fprintf('\n========== NORMALIZED FIST-TO-REST RATIOS ==========\n');
disp(NormalizedRatioTable);

%% 16. SAVE NORMALIZATION PARAMETERS

normalizationFile = fullfile(scriptFolder, ...
    'EMG_Normalization.mat');

save(normalizationFile, ...
    'ScaleFactors', ...
    'NinaPro_RestMean', ...
    'Shimmer_RestMean', ...
    'FeatureNames', ...
    'thresholdZC', ...
    'thresholdSSC');

fprintf('\nNormalization parameters saved to:\n%s\n', ...
    normalizationFile);

%% 17. PLOT NORMALIZED FEATURE DISTRIBUTIONS

figure('Name','Two-Channel Rest-Based Normalization');

for k = 1:numFeatures

    subplot(2,5,k);

    plotData = [ ...
        ninaproRestScaled(:,k); ...
        shimmerRestScaled(calibrationMask,k); ...
        shimmerRestScaled(validationMask,k); ...
        ninaproFistScaled(:,k); ...
        shimmerFistScaled(:,k)];

    groupLabels = [ ...
        ones(size(ninaproRestScaled,1),1); ...
        2*ones(sum(calibrationMask),1); ...
        3*ones(sum(validationMask),1); ...
        4*ones(size(ninaproFistScaled,1),1); ...
        5*ones(size(shimmerFistScaled,1),1)];

    boxplot(plotData, groupLabels, ...
        'Labels', {'Nina Rest', ...
        'Shimmer Cal', ...
        'Shimmer Val', ...
        'Nina Fist', ...
        'Shimmer Fist'});

    title(FeatureNames{k});
    ylabel('Normalized feature value');
    grid on;

end

sgtitle('Two-Channel Rest-Based Normalization');

%% 18. EXPORT NORMALIZED DATA FOR RANDOM FOREST

% NinaPro training/reference data
X_NinaPro = [
    ninaproFistScaled;
    ninaproRestScaled
];

% NinaPro labels: 6 = fist, 0 = rest
Y_NinaPro = [
    6 * ones(size(ninaproFistScaled,1),1);
    zeros(size(ninaproRestScaled,1),1)
];

% Normalized Shimmer test data
X_Shimmer = [
    shimmerFistScaled;
    shimmerRestScaled
];

% Shimmer labels use the same convention
Y_Shimmer = [
    6 * ones(size(shimmerFistScaled,1),1);
    zeros(size(shimmerRestScaled,1),1)
];

outputFile = fullfile(scriptFolder, ...
    'EMG_Normalized_RF_Data.mat');

save(outputFile, ...
    'X_NinaPro', 'Y_NinaPro', ...
    'X_Shimmer', 'Y_Shimmer', ...
    'FeatureNames', ...
    'ScaleFactors', ...
    'thresholdZC', 'thresholdSSC', ...
    '-v7.3');

fprintf('\nRandom Forest data exported successfully!\n');

fprintf('NinaPro: %d windows, %d features\n', ...
    size(X_NinaPro,1), size(X_NinaPro,2));

fprintf('Shimmer: %d windows, %d features\n', ...
    size(X_Shimmer,1), size(X_Shimmer,2));

fprintf('Saved to: %s\n', outputFile);

fprintf('\nAnalysis complete.\n');

%% LOCAL FUNCTIONS

function auc = calculateAUC(labels, scores)

    % Direction-independent AUC

    [~,~,~,rawAUC] = perfcurve(labels, scores, 1);

    auc = max(rawAUC, 1-rawAUC);

end
