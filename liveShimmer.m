

function liveShimmer(onCalibration, onFeatures)

clc;

%% SETTINGS

comPort = '6';

fs = 2000;              % EXG sampling frequency
generalFs = 2048;       % General Shimmer sampling frequency

scriptFolder = fileparts(mfilename('fullpath'));

normalizationFile = fullfile(scriptFolder, ...
    'EMG_Normalization.mat');


%% LOAD NORMALIZATION PARAMETERS

if ~isfile(normalizationFile)
    error('EMG_Normalization.mat not found: %s', normalizationFile);
end

normalization = load(normalizationFile);

requiredFields = {
    'FeatureNames'
    'ScaleFactors'
    'AdditiveOffsets'
    'thresholdZC'
    'thresholdSSC'
    'Window_Duration'
    'WindowOverlap'
};

for k = 1:numel(requiredFields)

    if ~isfield(normalization, requiredFields{k})

        error('Missing field in normalization file: %s', ...
            requiredFields{k});

    end

end

expectedFeatureNames = [
    "MAV1", "MAV2", ...
    "RMS1", "RMS2", ...
    "WL1", "WL2", ...
    "ZC1", "ZC2", ...
    "SSC1", "SSC2", ...
    "ChannelCorr", ...
    "LogTotalEnergy", ...
    "LogVar1", "LogVar2", ...
    "MDF1", "MDF2", ...
    "MNF1", "MNF2", ...
    "RatioMAV", "RatioWL", ...
    "SumRMS", "DiffRMS", ...
    "SumWL", "DiffWL"
];

featureNames = string(normalization.FeatureNames(:))';

if numel(normalization.ScaleFactors) ~= 24
    error('Expected exactly 24 scale factors.');
end

if numel(normalization.AdditiveOffsets) ~= 24
    error('Expected exactly 24 additive offsets.');
end

if numel(featureNames) ~= 24
    error('Expected exactly 24 feature names.');
end

if ~isequal(featureNames, expectedFeatureNames)
    error('Feature order does not match the expected 24-feature order.');
end

liveScaleFactors = normalization.ScaleFactors(:)';
liveAdditiveOffsets = normalization.AdditiveOffsets(:)';

thresholdZC = normalization.thresholdZC;
thresholdSSC = normalization.thresholdSSC;

windowDuration = normalization.Window_Duration;
windowOverlap = normalization.WindowOverlap;


%% INITIALIZE PROCESSING

state = [];

windowCounter = 0;
diagnosticsPrinted = false;

fprintf('\n====================================\n');
fprintf('       LIVE SHIMMER EMG MODE\n');
fprintf('====================================\n');

fprintf('COM port: %s\n', comPort);
fprintf('EXG sampling frequency: %d Hz\n', fs);
fprintf('General sampling frequency: %d Hz\n', generalFs);

fprintf('Number of features: %d\n', numel(featureNames));
fprintf('Window duration: %.3f seconds\n', windowDuration);
fprintf('Window overlap: %.0f%%\n', windowOverlap * 100);


%% CONNECT TO SHIMMER

shimmer = ShimmerHandleClass(comPort);

cleanupObject = onCleanup(@() cleanupShimmer(shimmer));

SensorMacros = SetEnabledSensorsMacrosClass;

fprintf('\nConnecting to Shimmer...\n');

if ~shimmer.connect
    error('Could not connect to Shimmer on %s.', comPort);
end

fprintf('Connected successfully.\n');


%% CONFIGURE SHIMMER

% Select EMG board
if ~shimmer.setinternalboard('EMG')
    error('Could not select EMG board.');
end

% Configure general sampling rate
actualGeneralFs = shimmer.setsamplingrate(generalFs);

if ~isnumeric(actualGeneralFs) || ...
        ~isscalar(actualGeneralFs) || ...
        ~isfinite(actualGeneralFs)

    error('Could not configure general sampling rate.');

end

fprintf('Actual general sampling rate: %.2f Hz\n', ...
    actualGeneralFs);


%% CONFIGURE EXG1

fprintf('\nConfiguring EXG1...\n');

% Existing validated EMG configuration:
% 2000 SPS, gain 12, recommended EMG input mapping.

configEXG1 = [4 160 16 105 96 32 0 0 2 3];

successEXG1 = shimmer.setexgconfiguration(configEXG1, 1);

if ~successEXG1
    error('Could not configure EXG1.');
end

fprintf('EXG1 configuration written successfully.\n');


%% CONFIGURE REFERENCE ELECTRODE

if ~shimmer.setexgreferenceelectrodeconfiguration(0)
    error('Could not configure reference electrode.');
end

fprintf('Reference electrode configured.\n');


%% VERIFY CONFIGURATION

fprintf('\n--- SHIMMER DIAGNOSTICS ---\n');

fprintf('Shimmer version: %d\n', shimmer.ShimmerVersion);

fprintf('Firmware compatibility code: %d\n', ...
    shimmer.FirmwareCompatibilityCode);

fprintf('General sampling rate: %.2f Hz\n', ...
    shimmer.SamplingRate);

rate1 = shimmer.getexgrate(1);

fprintf('EXG1 rate register: %d\n', rate1);

if rate1 ~= 4
    error('EXG1 is not configured for 2000 Hz.');
end

fprintf('EXG1 configured for 2000 Hz.\n');


%% ENABLE ONLY EXG1

shimmer.disableallsensors;

if ~shimmer.setenabledsensors(SensorMacros.EXG1, 1)
    error('Could not enable EXG1.');
end

disp('Enabled signals:');
disp(shimmer.getenabledsignalnames());

fprintf('---------------------------\n');


%% START STREAMING

if ~shimmer.start
    error('Could not start Shimmer streaming.');
end

fprintf('\nStreaming started.\n');
fprintf('Press Ctrl+C to stop.\n');

%% INDIVIDUAL REST CALIBRATION

calibrationDuration = 10;
calibrationTargetSamples = round(calibrationDuration * fs);

calibrationSampleCount = 0;
calibrationFeatures = zeros(0, 24);
calibrationState = [];
calibrationComplete = false;

calibrationFolder = fullfile(scriptFolder, 'RestCalibrations');

if ~exist(calibrationFolder, 'dir')
    mkdir(calibrationFolder);
end

featureNames = { ...
    'MAV1', 'MAV2', ...
    'RMS1', 'RMS2', ...
    'WL1', 'WL2', ...
    'ZC1', 'ZC2', ...
    'SSC1', 'SSC2', ...
    'ChannelCorr', ...
    'LogTotalEnergy', ...
    'LogVar1', 'LogVar2', ...
    'MDF1', 'MDF2', ...
    'MNF1', 'MNF2', ...
    'RatioMAV', 'RatioWL', ...
    'SumRMS', 'DiffRMS', ...
    'SumWL', 'DiffWL'};

fprintf('\nREST CALIBRATION: First 10 seconds\n');
fprintf('Keep your muscles relaxed.\n');
fprintf('Target: %d samples per channel.\n\n', ...
    calibrationTargetSamples);

%% ACQUISITION LOOP

channel1Index = [];
channel2Index = [];
timestampIndex = [];

while true

    % Read new data
    [newData, signalNameArray] = shimmer.getdata('c');

    if isempty(newData)
        pause(0.01);
        continue;
    end

    % Identify channels once
    if isempty(channel1Index)

        channelNames = string(signalNameArray(:));

        channel1Index = find(channelNames == "EXG1 CH1", 1);
        channel2Index = find(channelNames == "EXG1 CH2", 1);
        timestampIndex = find(contains(channelNames, "Time Stamp"), 1);

        if isempty(channel1Index) || isempty(channel2Index)

            error(['Could not identify both EMG channels. ', ...
                'Available channels: %s'], ...
                strjoin(channelNames, ', '));

        end

        if isempty(timestampIndex)
            error('Could not identify the timestamp channel.');
        end

        fprintf('\nBoth EMG channels identified:\n');
        fprintf('Channel 1: %s\n', channelNames(channel1Index));
        fprintf('Channel 2: %s\n', channelNames(channel2Index));

    end


    %% EXTRACT TWO EMG CHANNELS

    rawChunk = double(newData(:, ...
        [channel1Index, channel2Index]));

    timestamps = double(newData(:, timestampIndex));

    if isempty(rawChunk)
        continue;
    end

    if any(~isfinite(rawChunk), 'all')
        warning('Invalid EMG samples received. Skipping chunk.');
        continue;
    end
    
    
%% SEPARATE CALIBRATION DATA FROM LIVE DATA

% By default, process the entire chunk as live data.
liveChunk = rawChunk;

if ~calibrationComplete

    % Calculate how many samples are still needed for calibration.
    remainingSamples = calibrationTargetSamples - calibrationSampleCount;

    samplesToUse = min(size(rawChunk, 1), remainingSamples);

    % First part belongs exclusively to rest calibration.
    calibrationChunk = rawChunk(1:samplesToUse, :);

    % Any remaining samples belong to live recognition.
    liveChunk = rawChunk(samplesToUse+1:end, :);

    % Process calibration samples.
    [newCalibrationFeatures, calibrationState] = processEMGChunk( ...
        calibrationChunk, fs, calibrationState, ...
        thresholdZC, thresholdSSC, ...
        windowDuration, windowOverlap);

    if ~isempty(newCalibrationFeatures)
        calibrationFeatures = [
            calibrationFeatures
            newCalibrationFeatures
        ];
    end

    calibrationSampleCount = calibrationSampleCount + samplesToUse;

    fprintf('Rest calibration: %d / %d samples | %d feature windows\n', ...
        calibrationSampleCount, ...
        calibrationTargetSamples, ...
        size(calibrationFeatures, 1));

    %% CALIBRATION COMPLETE

    if calibrationSampleCount >= calibrationTargetSamples

        restFeatures = calibrationFeatures;

        if size(restFeatures, 2) ~= 24
            error('Calibration feature matrix must have 24 columns.');
        end

        % Save calibration data.
        calibrationFs = fs;
        windowDurationSaved = windowDuration;
        windowOverlapSaved = windowOverlap;
        calibrationDurationSaved = calibrationDuration;
        savedAt = datetime('now');

        timestamp = char(datetime('now', ...
            'Format', 'yyyyMMdd_HHmmss'));

        calibrationFile = fullfile(calibrationFolder, ...
            ['RestFeatures_' timestamp '.mat']);

        save(calibrationFile, ...
            'restFeatures', ...
            'featureNames', ...
            'calibrationFs', ...
            'windowDurationSaved', ...
            'windowOverlapSaved', ...
            'calibrationDurationSaved', ...
            'calibrationSampleCount', ...
            'savedAt');

        %% CROSS-DEVICE NORMALIZATION

        [normalizedRestFeatures, restMask] = normalizeLiveFeatures( ...
            restFeatures, ...
            liveScaleFactors, ...
            liveAdditiveOffsets);

        if size(normalizedRestFeatures, 2) ~= 24
            error('Expected 24 normalized calibration features.');
        end

        %% TRANSFER FILTER STATE

        % Preserve continuous filtering, but discard calibration windows.
        state = calibrationState;
        state.buffer = zeros(0, 2);

        %% SEND CALIBRATION TO MAIN

        calibrationComplete = true;

        if nargin >= 1 && ~isempty(onCalibration)
            onCalibration(normalizedRestFeatures);
        end

        fprintf('\nREST CALIBRATION COMPLETE!\n');
        fprintf('Samples per channel: %d\n', calibrationSampleCount);
        fprintf('Feature matrix: %d x %d\n', ...
            size(restFeatures, 1), size(restFeatures, 2));
        fprintf('Saved to: %s\n\n', calibrationFile);

    end
end


    %% ONE-TIME ACQUISITION DIAGNOSTICS

    if ~diagnosticsPrinted && size(rawChunk, 1) > 1

        timestampDiff = diff(timestamps);

        validDiff = timestampDiff( ...
            isfinite(timestampDiff) & timestampDiff > 0);

        fprintf('\n--- ACQUISITION DIAGNOSTICS ---\n');

        if ~isempty(validDiff)

            measuredFs = 1000 / median(validDiff);

            fprintf('Median timestamp difference: %.6f ms\n', ...
                median(validDiff));

            fprintf('Timestamp-derived rate: %.2f Hz\n', ...
                measuredFs);

        end

        repeated1 = mean(diff(rawChunk(:,1)) == 0) * 100;
        repeated2 = mean(diff(rawChunk(:,2)) == 0) * 100;

        fprintf('Repeated CH1 samples: %.2f%%\n', repeated1);
        fprintf('Repeated CH2 samples: %.2f%%\n', repeated2);

        fprintf('Processing frequency: %d Hz\n', fs);

        fprintf('-------------------------------\n\n');

        diagnosticsPrinted = true;

    end


    %% PROCESS INCOMING EMG DATA
    
    if isempty(liveChunk)
    continue;
end
    [features, state] = processEMGChunk( ...
        liveChunk, ...
        fs, ...
        state, ...
        thresholdZC, ...
        thresholdSSC, ...
        windowDuration, ...
        windowOverlap);

    if isempty(features)
        continue;
    end

    if size(features, 2) ~= 24
        error('Expected 24 extracted features, received %d.', ...
            size(features, 2));
    end


    %% NORMALIZE FEATURES

    [normalizedFeatures, normalizedMask] = ...
        normalizeLiveFeatures( ...
            features, ...
            liveScaleFactors, ...
            liveAdditiveOffsets);

    if size(normalizedFeatures, 2) ~= 24
        error('Expected 24 normalized features.');
    end

    %% SEND NORMALIZED FEATURES TO MAIN

    if nargin >= 2 && ~isempty(onFeatures)
        onFeatures(normalizedFeatures);
    end

end
end
   

%% CLEANUP

function cleanupShimmer(shimmer)

fprintf('\nStopping Shimmer...\n');

try
    shimmer.stop;
catch
end

try
    shimmer.disconnect;
catch
end

fprintf('Shimmer disconnected.\n');

end
