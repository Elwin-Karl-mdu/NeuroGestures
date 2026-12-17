

%% Automatically segment Shimmer EMG into active and resting periods
function [totalActive, totalRest] = segment_shimmer(inputFile, outputFolder)

%% Settings

Fs = 2048;

subject = 'Shimmer_9C65';

movement = 1;
movementName = 'Fist';

expectedRepetitions = 6;

% RMS detection settings
windowDuration = 0.100;
minActiveDuration = 0.5;
minRestGap = 0.25;
minRestDuration = 0.5;

%% Load Shimmer data

data = load(inputFile);

% Load BOTH channels
emgCH1 = double(data.Shimmer_9C65_EMG_CH1_24BIT_CAL(:));
emgCH2 = double(data.Shimmer_9C65_EMG_CH2_24BIT_CAL(:));

% Check channel lengths
if length(emgCH1) ~= length(emgCH2)
    error('The two EMG channels have different lengths.');
end

% Combine into samples x channels
emg = [emgCH1, emgCH2];

N = size(emg, 1);

t = (0:N-1)' / Fs;

fprintf('\nLoaded Shimmer recording\n');
fprintf('Samples: %d\n', N);
fprintf('Duration: %.2f seconds\n', t(end));
fprintf('Sampling frequency: %d Hz\n', Fs);
fprintf('Channels: %d\n', size(emg,2));

%% Filter BOTH channels

[filteredEMG, ~] = filterEMG(emg, Fs, [], "realtime");

% Use channel 1 for segmentation, preserving previous behaviour
detectionSignal = filteredEMG(:,1);

fprintf('Filtered CH1 range: %.6f to %.6f\n', ...
    min(filteredEMG(:,1)), max(filteredEMG(:,1)));

fprintf('Filtered CH2 range: %.6f to %.6f\n', ...
    min(filteredEMG(:,2)), max(filteredEMG(:,2)));

%% Plot first 0.25 seconds

figure;

subplot(2,1,1);
plot((0:min(499,N-1))/Fs, emg(1:min(500,N),1));
title('Raw EMG CH1 - First 0.25 seconds');
xlabel('Time (s)');
ylabel('Amplitude');
grid on;

subplot(2,1,2);
plot((0:min(499,N-1))/Fs, filteredEMG(1:min(500,N),1));
title('Filtered EMG CH1 - First 0.25 seconds');
xlabel('Time (s)');
ylabel('Amplitude');
grid on;

%% Calculate RMS envelope using CH1

windowSamples = round(windowDuration * Fs);

rmsEnvelope = sqrt(movmean(detectionSignal.^2, windowSamples));

%% Estimate resting activity automatically

sortedEnvelope = sort(rmsEnvelope);

nLow = max(10, round(0.30 * length(sortedEnvelope)));

lowActivity = sortedEnvelope(1:nLow);

baseline = median(lowActivity);

noiseMAD = median(abs(lowActivity - baseline));

robustNoise = 1.4826 * noiseMAD;

% Adaptive hysteresis thresholds

thresholdOn = baseline + ...
    max(4 * robustNoise, 0.15 * max(baseline, eps));

thresholdOff = baseline + ...
    max(2 * robustNoise, 0.08 * max(baseline, eps));

fprintf('\nDetection thresholds:\n');
fprintf('Rest baseline: %.6f\n', baseline);
fprintf('Threshold ON: %.6f\n', thresholdOn);
fprintf('Threshold OFF: %.6f\n', thresholdOff);

%% Detect activity

activeMask = rmsEnvelope > thresholdOff;

edges = diff([0; double(activeMask); 0]);

startIdx = find(edges == 1);
endIdx = find(edges == -1) - 1;

% Only retain regions that cross the upper threshold

valid = false(length(startIdx), 1);

for i = 1:length(startIdx)

    valid(i) = any( ...
        rmsEnvelope(startIdx(i):endIdx(i)) >= thresholdOn);

end

startIdx = startIdx(valid);
endIdx = endIdx(valid);

%% Merge short gaps between contractions

i = 1;

while i < length(startIdx)

    gap = startIdx(i+1) - endIdx(i) - 1;

    if gap <= round(minRestGap * Fs)

        endIdx(i) = endIdx(i+1);

        startIdx(i+1) = [];
        endIdx(i+1) = [];

    else

        i = i + 1;

    end

end

%% Remove very short activity regions

duration = (endIdx - startIdx + 1) / Fs;

valid = duration >= minActiveDuration;

startIdx = startIdx(valid);
endIdx = endIdx(valid);

numDetected = length(startIdx);

fprintf('\nDetected contractions: %d\n', numDetected);

if numDetected ~= expectedRepetitions

    warning(['Expected %d contractions, but detected %d. ' ...
        'Inspect the detection plot before using the segments.'], ...
        expectedRepetitions, numDetected);

end

%% Plot raw filtered EMG and RMS envelope

figure('Name', 'Shimmer EMG Segmentation');

subplot(2,1,1);

plot(t, detectionSignal);
grid on;

xlabel('Time (seconds)');
ylabel('Amplitude');
title('Filtered Shimmer EMG CH1');

subplot(2,1,2);

plot(t, rmsEnvelope, 'b');
hold on;
grid on;

yline(thresholdOn, 'r--', 'Threshold ON');
yline(thresholdOff, 'k--', 'Threshold OFF');

for rep = 1:numDetected

    xline(t(startIdx(rep)), 'g--');
    xline(t(endIdx(rep)), 'm--');

end

xlabel('Time (seconds)');
ylabel('RMS amplitude');
title('Automatic Activity Detection - CH1');

%% Create output folder

movementFolder = fullfile(outputFolder, ...
    subject, sprintf('M%d', movement));

if ~exist(movementFolder, 'dir')
    mkdir(movementFolder);
end

%% Save active repetitions

totalActive = 0;
totalRest = 0;

for rep = 1:numDetected

    idx = startIdx(rep):endIdx(rep);

    % Save BOTH channels
    signal = emg(idx,:);
    filteredSignal = filteredEMG(idx,:);

    label = 1;
    repetition = rep;

    filename = sprintf('%s_M%d_R%d.mat', ...
        subject, movement, rep);

    save(fullfile(movementFolder, filename), ...
        'signal', 'filteredSignal', 'Fs', ...
        'subject', 'movement', 'repetition', ...
        'label', 'movementName');

    totalActive = totalActive + 1;

end

%% Find resting periods

if numDetected > 0

    restStart = [1; endIdx(:) + 1];
    restEnd = [startIdx(:) - 1; N];

    %% Save resting periods

    for rest = 1:length(restStart)

        if restEnd(rest) < restStart(rest)
            continue;
        end

        idx = restStart(rest):restEnd(rest);

        restDuration = length(idx) / Fs;

        if restDuration < minRestDuration
            continue;
        end

        % Save BOTH channels
        signal = emg(idx,:);
        filteredSignal = filteredEMG(idx,:);

        label = 0;
        restNumber = rest;

        filename = sprintf('%s_M%d_Rest%d.mat', ...
            subject, movement, rest);

        save(fullfile(movementFolder, filename), ...
            'signal', 'filteredSignal', 'Fs', ...
            'subject', 'movement', 'restNumber', ...
            'label', 'movementName');

        totalRest = totalRest + 1;

    end

end

%% Segmentation summary

fprintf('\n--- Segmentation summary ---\n');

fprintf('Expected contractions: %d\n', expectedRepetitions);
fprintf('Detected contractions: %d\n', numDetected);

fprintf('Saved active segments: %d\n', totalActive);
fprintf('Saved resting segments: %d\n', totalRest);

fprintf('Total saved files: %d\n', ...
    totalActive + totalRest);

if numDetected == expectedRepetitions

    fprintf('\nExpected number of contractions detected.\n');

else

    warning('Check segmentation plot before using the dataset.');

end

end
