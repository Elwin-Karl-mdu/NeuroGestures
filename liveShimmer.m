
function liveShimmer()

clc;

%% SETTINGS
comPort = '6';

fs = 2000;              % Actual EXG sampling frequency
generalFs = 2048;       % General Shimmer sampling frequency

scriptFolder = fileparts(mfilename('fullpath'));

%% LOAD NORMALIZATION PARAMETERS
normalizationFile = fullfile(scriptFolder, ...
    'EMG_Normalization.mat');

if ~isfile(normalizationFile)
    error('EMG_Normalization.mat not found.');
end

normalization = load(normalizationFile);

if ~isfield(normalization, 'ScaleFactors') || ...
        numel(normalization.ScaleFactors) < 6
    error('ScaleFactors must contain at least 6 values.');
end

% Feature order:
% MAV1 MAV2 RMS1 RMS2 WL1 WL2 ZC1 ZC2 SSC1 SSC2

liveScaleFactors = [
    normalization.ScaleFactors(1:6), ...
    1, 1, 1, 1
];

%% INITIALIZE PROCESSING
state = [];
windowCounter = 0;

featureNames = {
    'MAV1', 'MAV2', ...
    'RMS1', 'RMS2', ...
    'WL1', 'WL2', ...
    'ZC1', 'ZC2', ...
    'SSC1', 'SSC2'
};

fprintf('\n====================================\n');
fprintf('       LIVE SHIMMER EMG MODE\n');
fprintf('====================================\n');

fprintf('COM port: %s\n', comPort);
fprintf('EXG sampling frequency: %d Hz\n', fs);
fprintf('General sampling frequency: %d Hz\n', generalFs);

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

% Both EMG channels are handled by EXG1.
% EXG2 is not used for the normal EMG measurement configuration.

fprintf('\nConfiguring EXG1...\n');

% Existing validated EMG configuration:
% 2000 SPS, gain 12, recommended EMG input mapping.
configEXG1 = [4 160 16 105 96 32 0 0 2 3];

successEXG1 = shimmer.setexgconfiguration(configEXG1, 1);

if ~successEXG1
    error('Could not configure EXG1.');
end

fprintf('EXG1 configuration written successfully.\n');

% Configure reference electrode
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

%% ACQUISITION LOOP

channel1Index = [];
channel2Index = [];

while true

    % Read new data
    [newData, signalNameArray] = shimmer.getdata('c');

    % Inspect first received data
    if ~isempty(newData) && windowCounter == 0

        fprintf('\nReceived data dimensions:\n');
        disp(size(newData));

        fprintf('Received signal names:\n');
        disp(signalNameArray);

    end

    if isempty(newData)
        pause(0.01);
        continue;
    end
    % TEMPORARY: Check timestamp increments
if windowCounter == 0

    timestamps = double(newData(:,1));

    if numel(timestamps) > 1

        timestampDiff = diff(timestamps);

        fprintf('\nTimestamp samples:\n');
        disp(timestamps(1:min(10,end)));

        fprintf('Median timestamp difference: %.6f\n', ...
            median(timestampDiff));

    end

end

    % Identify EMG channels
if isempty(channel1Index)

    channelNames = string(signalNameArray);

    channel1Index = find(channelNames == "EXG1 CH1", 1);
    channel2Index = find(channelNames == "EXG1 CH2", 1);

    if isempty(channel1Index) || isempty(channel2Index)

        error(['Could not identify both EMG channels. ', ...
            'Available channels: %s'], ...
            strjoin(channelNames, ', '));

    end

    fprintf('Both EMG channels identified:\n');
    fprintf('Channel 1: %s\n', channelNames(channel1Index));
    fprintf('Channel 2: %s\n', channelNames(channel2Index));

end

    % Extract two EMG channels
    rawChunk = double(newData(:, ...
        [channel1Index, channel2Index]));

    if isempty(rawChunk)
        continue;
    end

    if any(~isfinite(rawChunk), 'all')
        warning('Invalid EMG samples received. Skipping chunk.');
        continue;
    end
    
    if size(rawChunk, 1) > 1

    repeated1 = mean(diff(rawChunk(:,1)) == 0) * 100;
    repeated2 = mean(diff(rawChunk(:,2)) == 0) * 100;

    fprintf('Repeated samples: CH1 %.2f%% | CH2 %.2f%%\n', ...
        repeated1, repeated2);

    end
    timestamps = double(newData(:,1));
    
    if numel(timestamps) > 1
    
        measuredFs = ...
            (numel(timestamps)-1) * 1000 / ...
            (timestamps(end)-timestamps(1));
    
        fprintf('Timestamp-derived rate: %.2f Hz\n', measuredFs);
    
    end
    % Process incoming samples
    [features, state] = processEMGChunk(rawChunk, fs, state);

    if isempty(features)
        continue;
    end

    % Normalize extracted features
    [normalizedFeatures, normalizedMask] = ...
        normalizeLiveFeatures(features, liveScaleFactors);

    % Display completed windows
    for row = 1:size(normalizedFeatures, 1)

        windowCounter = windowCounter + 1;

        fprintf('\nWindow %d\n', windowCounter);

        for k = 1:numel(featureNames)

            fprintf('%-5s: %12.6f\n', ...
                featureNames{k}, normalizedFeatures(row, k));

        end

        fprintf('Features with scale factors: %d / 10\n', ...
            sum(normalizedMask));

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
