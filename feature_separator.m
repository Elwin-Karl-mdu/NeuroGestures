%% Detect muscle activity using EMG amplitude

clear;
clc;
close all;

%% Settings

inputFolder = 'Reduced_dataset';

Fs = 2000;
Exercise = 17;
Repetitions = 6;
channels = [1 2];

windowTime = 0.2;

thresholdHighFactor = 9.4;
thresholdLowFactor = 4.8;

minActiveTime = 0.75;
minRestTime = 1.0;

baselineTime = 1.5;

plotStart = 475;
plotDuration = 90;

%% Adaptive threshold settings

adaptiveWindowTime = 30;
adaptiveUpdateTime = 0.25;

baselinePercentile = 20;
activityPercentile = 90;

highRatio = 0.25;
lowRatio = 0.10;
%% Find dataset

files = dir(fullfile(inputFolder, '**', ...
    'S1_E1_A1_reduced.mat'));

if isempty(files)
    error('No dataset files found.');
end

data = load(fullfile(files(1).folder, files(1).name));

emg = double(data.emg(:, channels));

t = (0:size(emg,1)-1)' / Fs;

%% Calculate moving RMS

windowSamples = round(windowTime * Fs);

rms1 = sqrt(movmean(emg(:,1).^2, windowSamples));
rms2 = sqrt(movmean(emg(:,2).^2, windowSamples));

% Combine both channels
combinedRMS = sqrt(rms1.^2 + rms2.^2);

%% Calculate adaptive thresholds

N = length(combinedRMS);

adaptiveWindow = round(adaptiveWindowTime * Fs);
updateSamples = round(adaptiveUpdateTime * Fs);

halfWindow = floor(adaptiveWindow / 2);

% Calculate thresholds every 0.25 seconds
updateIdx = unique([1:updateSamples:N, N]);

localBaseline = zeros(size(updateIdx));
localActivity = zeros(size(updateIdx));

for i = 1:length(updateIdx)

    centerIdx = updateIdx(i);

    firstIdx = max(1, centerIdx - halfWindow);
    lastIdx = min(N, centerIdx + halfWindow);

    localWindow = combinedRMS(firstIdx:lastIdx);

    % Estimate resting and active signal levels
    localBaseline(i) = prctile(localWindow, ...
        baselinePercentile);

    localActivity(i) = prctile(localWindow, ...
        activityPercentile);

end

% Interpolate to original sampling rate
baseline = interp1(updateIdx, localBaseline, ...
    (1:N)', 'linear');

activityLevel = interp1(updateIdx, localActivity, ...
    (1:N)', 'linear');

% Calculate adaptive thresholds
signalRange = activityLevel - baseline;

thresholdHigh = baseline + highRatio * signalRange;
thresholdLow = baseline + lowRatio * signalRange;
%% Detect muscle activity using adaptive hysteresis

active = false(size(combinedRMS));

state = false;

for i = 1:length(combinedRMS)

    if state == false

        % Rest -> Active
        if combinedRMS(i) > thresholdHigh(i)
            state = true;
        end

    else

        % Active -> Rest
        if combinedRMS(i) < thresholdLow(i)
            state = false;
        end

    end

    active(i) = state;

end
%% Fill short resting periods

minRestSamples = round(minRestTime * Fs);

edges = diff([0; double(~active); 0]);

restStart = find(edges == 1);
restEnd = find(edges == -1) - 1;

for i = 1:length(restStart)

    duration = restEnd(i) - restStart(i) + 1;

    if duration < minRestSamples && ...
       restStart(i) > 1 && ...
       restEnd(i) < length(active)

        active(restStart(i):restEnd(i)) = true;

    end
end

%% Remove short muscle activations

minActiveSamples = round(minActiveTime * Fs);

edges = diff([0; double(active); 0]);

activeStart = find(edges == 1);
activeEnd = find(edges == -1) - 1;

for i = 1:length(activeStart)

    duration = activeEnd(i) - activeStart(i) + 1;

    if duration < minActiveSamples

        active(activeStart(i):activeEnd(i)) = false;

    end
end

%% Find final activity segments

edges = diff([0; double(active); 0]);

startIdx = find(edges == 1);
endIdx = find(edges == -1) - 1;

numDetected = length(startIdx);
numExpected = Exercise * Repetitions;

fprintf('Expected repetitions: %d\n', numExpected);
fprintf('Detected repetitions: %d\n', numDetected);

%% Visualize activity detection

figure('Name', 'EMG Activity Detection', ...
       'Color', 'w', ...
       'Position', [100 100 1400 850]);

%% Flexor

subplot(5,1,1);
plot(t, emg(:,1), 'b');

title('Flexor digitorum');
ylabel('Amplitude');
ylim([-2e-4 2e-4]);
grid on;

%% Extensor

subplot(5,1,2);
plot(t, emg(:,2), 'Color', [0.85 0.33 0.1]);

title('Extensor digitorum');
ylabel('Amplitude');
ylim([-2e-4 2e-4]);
grid on;

%% Combined RMS

subplot(5,1,3);

plot(t, combinedRMS, 'b', 'LineWidth', 1.2);
hold on;

plot(t, thresholdHigh, '--r', 'LineWidth', 1.5);
plot(t, thresholdLow, '--g', 'LineWidth', 1.5);

title('Combined RMS with adaptive thresholds');
ylabel('RMS');

legend('Combined RMS', ...
       'High threshold', ...
       'Low threshold', ...
       'Location', 'northeast');

ylim auto;
grid on;
%% Detected activity

subplot(5,1,4);
stairs(t, active, 'LineWidth', 1.5);

title('Detected muscle activity');
ylabel('State');
ylim([-0.1 1.1]);
yticks([0 1]);
yticklabels({'Rest', 'Active'});
grid on;

%% Reference activity

subplot(5,1,5);
stairs(t, data.restimulus ~= 0, 'LineWidth', 1.5);

title('NinaPro corrected activity label');
ylabel('State');
xlabel('Time [s]');
ylim([-0.1 1.1]);
yticks([0 1]);
yticklabels({'Rest', 'Active'});
grid on;

%% Link time axes

linkaxes(findall(gcf, 'Type', 'axes'), 'x');

xlim([plotStart, plotStart + plotDuration]);

%% Analyze detected repetition durations

activeDuration = (endIdx - startIdx + 1) / Fs;

restDuration = ...
    (startIdx(2:end) - endIdx(1:end-1) - 1) / Fs;

figure('Color', 'w');

subplot(2,1,1);
bar(activeDuration);
yline(5, '--r', 'Expected duration');
title('Detected active durations');
xlabel('Detected repetition');
ylabel('Duration [s]');
grid on;

subplot(2,1,2);
bar(restDuration);
yline(3, '--r', 'Expected duration');
title('Detected resting durations');
xlabel('Detected repetition');
ylabel('Duration [s]');
grid on;

%% Find longest detected activation

[maxDuration, maxIdx] = max(activeDuration);

startTime = (startIdx(maxIdx) - 1) / Fs;
endTime = (endIdx(maxIdx) - 1) / Fs;

fprintf('\nLongest detected activation:\n');
fprintf('Repetition: %d\n', maxIdx);
fprintf('Start time: %.2f s\n', startTime);
fprintf('End time: %.2f s\n', endTime);
fprintf('Duration: %.2f s\n', maxDuration);

figure(1);
xlim([max(0, startTime - 5), endTime + 5]);