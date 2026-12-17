
%% COMPARE EMG FEATURES: NINAPRO VS SHIMMER
% Two-channel, Rest-only normalization.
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
%   1-2   MAV1, MAV2
%   3-4   RMS1, RMS2
%   5-6   WL1, WL2
%   7-8   ZC1, ZC2
%   9-10  SSC1, SSC2
%   11    ChannelCorr
%   12    LogTotalEnergy
%   13-14 LogVar1, LogVar2
%   15-16 MDF1, MDF2
%   17-18 MNF1, MNF2
%   19    RatioMAV
%   20    RatioWL
%   21-22 SumRMS, DiffRMS
%   23-24 SumWL, DiffWL
%
% IMPORTANT:
% The original normalization of features 1-10 is preserved.
% Only the newly added features receive additional normalization
% where appropriate.

clear;
clc;
close all;

%% 1. SETUP

scriptFolder = fileparts(mfilename('fullpath'));

ninaproFolder = fullfile(scriptFolder, 'Segmented_Filtered');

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
WindowOverlap = 0.5;

thresholdZC = 0.01;
thresholdSSC = 0.01;

FeatureNames = { ...
    'MAV1','MAV2', ...
    'RMS1','RMS2', ...
    'WL1','WL2', ...
    'ZC1','ZC2', ...
    'SSC1','SSC2', ...
    'ChannelCorr', ...
    'LogTotalEnergy', ...
    'LogVar1','LogVar2', ...
    'MDF1','MDF2', ...
    'MNF1','MNF2', ...
    'RatioMAV', ...
    'RatioWL', ...
    'SumRMS','DiffRMS', ...
    'SumWL','DiffWL'};

numFeatures = numel(FeatureNames);

assert(numFeatures == 24, ...
    'Expected exactly 24 features.');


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

    % Identify the Rest recording number from its filename.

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
        ninaproFistWindows{i}, thresholdZC, thresholdSSC, Fs_NinaPro);

end

for i = 1:length(ninaproRestWindows)

    ninaproRestFeatures(i,:) = ExtractFeatures( ...
        ninaproRestWindows{i}, thresholdZC, thresholdSSC, Fs_NinaPro);

end

for i = 1:length(shimmerFistWindows)

    shimmerFistFeatures(i,:) = ExtractFeatures( ...
        shimmerFistWindows{i}, thresholdZC, thresholdSSC, Fs_Shimmer);

end

for i = 1:length(shimmerRestWindows)

    shimmerRestFeatures(i,:) = ExtractFeatures( ...
        shimmerRestWindows{i}, thresholdZC, thresholdSSC, Fs_Shimmer);

end


%% 8. WL WINDOW-DURATION NORMALIZATION

% Preserve the same WL calculation as the previous comparison script.

ninaproFistFeatures(:,5:6) = ...
    ninaproFistFeatures(:,5:6) / Window_Duration;

ninaproRestFeatures(:,5:6) = ...
    ninaproRestFeatures(:,5:6) / Window_Duration;

shimmerFistFeatures(:,5:6) = ...
    shimmerFistFeatures(:,5:6) / Window_Duration;

shimmerRestFeatures(:,5:6) = ...
    shimmerRestFeatures(:,5:6) / Window_Duration;


% Sum and difference WL

ninaproFistFeatures(:,23:24) = ...
    ninaproFistFeatures(:,23:24) / Window_Duration;

ninaproRestFeatures(:,23:24) = ...
    ninaproRestFeatures(:,23:24) / Window_Duration;

shimmerFistFeatures(:,23:24) = ...
    shimmerFistFeatures(:,23:24) / Window_Duration;

shimmerRestFeatures(:,23:24) = ...
    shimmerRestFeatures(:,23:24) / Window_Duration;


fprintf('Feature extraction complete.\n');

fprintf('NinaPro fist: %d x %d\n', size(ninaproFistFeatures));
fprintf('NinaPro rest: %d x %d\n', size(ninaproRestFeatures));
fprintf('Shimmer fist: %d x %d\n', size(shimmerFistFeatures));
fprintf('Shimmer rest: %d x %d\n\n', size(shimmerRestFeatures));


%% 9. RAW FEATURE STATISTICS

fprintf('\n========== RAW FEATURE STATISTICS ==========\n');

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


%% 10. FIST-TO-REST RATIOS

% Restrict this comparison to nonnegative amplitude features.
% Ratios of signed or near-zero features are not meaningful.

fprintf('\n========== FIST-TO-REST RATIOS ==========\n');

ratioIndices = [1:6, 21:24];

NinaPro_Ratio = ...
    mean(ninaproFistFeatures(:,ratioIndices),1) ./ ...
    max(mean(ninaproRestFeatures(:,ratioIndices),1), eps);

Shimmer_Ratio = ...
    mean(shimmerFistFeatures(:,ratioIndices),1) ./ ...
    max(mean(shimmerRestFeatures(:,ratioIndices),1), eps);

RatioTable = table( ...
    string(FeatureNames(ratioIndices))', ...
    NinaPro_Ratio', ...
    Shimmer_Ratio', ...
    'VariableNames', ...
    {'Feature','NinaPro_Ratio','Shimmer_Ratio'});

disp(RatioTable);



%% 11. SHIMMER REST RECORDING SPLIT

fprintf('\n========== SHIMMER REST RECORDING SPLIT ==========\n');

% Use Rest1-4 for calibration and Rest5-8 for validation.
% If Rest8 does not exist, the script simply uses the recordings available.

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


%% 12. 24-FEATURE NORMALIZATION

% NinaPro is the reference dataset.
% Shimmer is the target dataset.
%
% Feature order:
%  1-6:   MAV, RMS, WL
%  7-10:  ZC, SSC
%  11:    ChannelCorr
%  12-14: LogTotalEnergy, LogVar1, LogVar2
%  15-18: MDF, MNF
%  19-20: RatioMAV, RatioWL
%  21-24: SumRMS, DiffRMS, SumWL, DiffWL

fprintf('\n========== 24-FEATURE NORMALIZATION ==========\n');

% NinaPro reference resting means
NinaPro_RestMean = mean(ninaproRestFeatures, 1);

% Shimmer calibration resting means ONLY
Shimmer_RestMean = mean( ...
    shimmerRestFeatures(calibrationMask,:), 1);

% Initialize all normalization parameters
ScaleFactors = ones(1,numFeatures);
AdditiveOffsets = zeros(1,numFeatures);


% ----------------------------------------------------------
% 1-6. MAV, RMS, WL
% Original method: independent rest-based scaling
% for each channel and feature.
% ----------------------------------------------------------

normalizationIndices = 1:6;

ScaleFactors(normalizationIndices) = ...
    NinaPro_RestMean(normalizationIndices) ./ ...
    Shimmer_RestMean(normalizationIndices);


% ----------------------------------------------------------
% 7-10. ZC and SSC
% Keep scale factors at 1.
% Adaptive thresholds are already applied during
% feature extraction in ExtractFeatures.m.
% ----------------------------------------------------------

ScaleFactors(7:10) = 1;


% ----------------------------------------------------------
% 11. ChannelCorr
% Keep unchanged.
% ----------------------------------------------------------

ScaleFactors(11) = 1;


% ----------------------------------------------------------
% 12-14. Logarithmic features
% Use additive offsets based on resting means.
% ----------------------------------------------------------

logIndices = 12:14;

AdditiveOffsets(logIndices) = ...
    NinaPro_RestMean(logIndices) - ...
    Shimmer_RestMean(logIndices);


% ----------------------------------------------------------
% 15-18. MDF and MNF
% Keep unchanged in Hz.
% ----------------------------------------------------------

ScaleFactors(15:18) = 1;


% ----------------------------------------------------------
% 19-20. Ratios
% Recalculate after MAV and WL normalization.
% No independent scaling or offset.
% ----------------------------------------------------------

ScaleFactors(19:20) = 1;
AdditiveOffsets(19:20) = 0;


% ----------------------------------------------------------
% 21-24. Sum/difference features
% Independent rest-based scaling for each feature.
% ----------------------------------------------------------

sumDiffIndices = 21:24;

ScaleFactors(sumDiffIndices) = ...
    NinaPro_RestMean(sumDiffIndices) ./ ...
    Shimmer_RestMean(sumDiffIndices);


% ----------------------------------------------------------
% Check normalization parameters
% ----------------------------------------------------------

if any(~isfinite(ScaleFactors)) || ...
   any(ScaleFactors([1:6,21:24]) <= 0)

    error('Invalid scaling factors. Check resting feature means.');

end

if any(~isfinite(AdditiveOffsets))
    error('Invalid feature offsets.');
end


% ----------------------------------------------------------
% Apply normalization to Shimmer
% ----------------------------------------------------------

shimmerFistScaled = ...
    shimmerFistFeatures .* ScaleFactors + AdditiveOffsets;

shimmerRestScaled = ...
    shimmerRestFeatures .* ScaleFactors + AdditiveOffsets;


% NinaPro remains unchanged
ninaproFistScaled = ninaproFistFeatures;
ninaproRestScaled = ninaproRestFeatures;


% ----------------------------------------------------------
% Recalculate RatioMAV and RatioWL AFTER normalization
% ----------------------------------------------------------

epsilon = 1e-12;

% RatioMAV = MAV1 / (MAV1 + MAV2)

shimmerFistScaled(:,19) = ...
    shimmerFistScaled(:,1) ./ ...
    (shimmerFistScaled(:,1) + ...
     shimmerFistScaled(:,2) + epsilon);

shimmerRestScaled(:,19) = ...
    shimmerRestScaled(:,1) ./ ...
    (shimmerRestScaled(:,1) + ...
     shimmerRestScaled(:,2) + epsilon);


% RatioWL = WL1 / (WL1 + WL2)

shimmerFistScaled(:,20) = ...
    shimmerFistScaled(:,5) ./ ...
    (shimmerFistScaled(:,5) + ...
     shimmerFistScaled(:,6) + epsilon);

shimmerRestScaled(:,20) = ...
    shimmerRestScaled(:,5) ./ ...
    (shimmerRestScaled(:,5) + ...
     shimmerRestScaled(:,6) + epsilon);


%% 13. DISPLAY NORMALIZATION PARAMETERS

NormalizationTable = table( ...
    FeatureNames', ...
    NinaPro_RestMean', ...
    Shimmer_RestMean', ...
    ScaleFactors', ...
    AdditiveOffsets', ...
    'VariableNames', { ...
    'Feature', ...
    'NinaPro_RestMean', ...
    'Shimmer_CalibrationRestMean', ...
    'ScaleFactor', ...
    'Offset'});

fprintf('\n========== NORMALIZATION PARAMETERS ==========\n');
disp(NormalizationTable);


%% 14. NORMALIZED FEATURE COMPARISON

% Calculate Shimmer calibration and validation means
Shimmer_CalibrationScaledMean = ...
    mean(shimmerRestScaled(calibrationMask,:), 1);

Shimmer_ValidationScaledMean = ...
    mean(shimmerRestScaled(validationMask,:), 1);

Shimmer_AllRestScaledMean = ...
    mean(shimmerRestScaled, 1);

NinaPro_RestScaledMean = ...
    mean(ninaproRestScaled, 1);

NinaPro_FistScaledMean = ...
    mean(ninaproFistScaled, 1);

Shimmer_FistScaledMean = ...
    mean(shimmerFistScaled, 1);


ComparisonTable = table( ...
    FeatureNames', ...
    NinaPro_RestScaledMean', ...
    Shimmer_CalibrationScaledMean', ...
    Shimmer_ValidationScaledMean', ...
    Shimmer_AllRestScaledMean', ...
    NinaPro_FistScaledMean', ...
    Shimmer_FistScaledMean', ...
    'VariableNames', { ...
    'Feature', ...
    'NinaPro_Rest', ...
    'Shimmer_CalibrationRest', ...
    'Shimmer_ValidationRest', ...
    'Shimmer_AllRest', ...
    'NinaPro_Fist', ...
    'Shimmer_Fist'});

fprintf('\n========== NORMALIZED FEATURE COMPARISON ==========\n');
disp(ComparisonTable);


%% 15. NORMALIZED FIST-TO-REST RATIOS

% These ratios are most meaningful for positive,
% amplitude-related features.

ratioIndices = [1:6, 21:24];

NinaPro_NormalizedRatio = nan(1,numFeatures);
Shimmer_NormalizedRatio = nan(1,numFeatures);

NinaPro_NormalizedRatio(ratioIndices) = ...
    mean(ninaproFistScaled(:,ratioIndices),1) ./ ...
    mean(ninaproRestScaled(:,ratioIndices),1);

Shimmer_NormalizedRatio(ratioIndices) = ...
    mean(shimmerFistScaled(:,ratioIndices),1) ./ ...
    mean(shimmerRestScaled(:,ratioIndices),1);

NormalizedRatioTable = table( ...
    FeatureNames', ...
    NinaPro_NormalizedRatio', ...
    Shimmer_NormalizedRatio', ...
    'VariableNames', { ...
    'Feature', ...
    'NinaPro_FistRestRatio', ...
    'Shimmer_FistRestRatio'});

fprintf('\n========== NORMALIZED FIST-TO-REST RATIOS ==========\n');
disp(NormalizedRatioTable);


%% 16. NORMALIZATION QUALITY: VALIDATION REST AND FIST

% Express differences in units of NinaPro resting standard deviation.

NinaPro_RestStd = std(ninaproRestFeatures, 0, 1);

NinaPro_RestStd(NinaPro_RestStd == 0) = NaN;

ValidationError = ...
    (Shimmer_ValidationScaledMean - NinaPro_RestScaledMean) ...
    ./ NinaPro_RestStd;

FistError = ...
    (Shimmer_FistScaledMean - NinaPro_FistScaledMean) ...
    ./ NinaPro_RestStd;

QualityTable = table( ...
    FeatureNames', ...
    ValidationError', ...
    FistError', ...
    'VariableNames', { ...
    'Feature', ...
    'ValidationRestError_NinaProStd', ...
    'FistError_NinaProRestStd'});

fprintf('\n========== NORMALIZATION QUALITY ==========\n');
disp(QualityTable);
%% 16.1 SAVE NORMALIZATION PARAMETERS

normalizationFile = fullfile(scriptFolder, ...
    'EMG_Normalization.mat');

save(normalizationFile, ...
    'FeatureNames', ...
    'ScaleFactors', ...
    'AdditiveOffsets', ...
    'thresholdZC', ...
    'thresholdSSC', ...
    'Window_Duration', ...
    'WindowOverlap', ...
    'Fs_NinaPro', ...
    'Fs_Shimmer', ...
    'NinaPro_RestMean', ...
    'Shimmer_RestMean', ...
    'calibrationIDs');

fprintf('\nNormalization parameters saved to:\n%s\n', ...
    normalizationFile);

figure('Name','24-Feature Normalization Comparison');

for k = 1:numFeatures

    subplot(4,6,k);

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
    ylabel('Normalized value');
    grid on;

end

sgtitle('24-Feature Rest-Based Normalization');




%% 19. PLOT NORMALIZED FEATURE DISTRIBUTIONS

figure('Name','NinaPro vs Shimmer: Normalized Features', ...
    'NumberTitle','off');

for k = 1:numFeatures

    subplot(4,6,k);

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
    ylabel('Feature value');
    grid on;

end

sgtitle('NinaPro vs Shimmer: Rest-Based Normalization');


%% LOCAL FUNCTIONS

function auc = calculateAUC(labels, scores)

    % Direction-independent AUC.

    [~,~,~,rawAUC] = perfcurve(labels, scores, 1);

    auc = max(rawAUC, 1-rawAUC);

end
