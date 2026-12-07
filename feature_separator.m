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
minChannelActiveTime = 0.5;

%% Signal processing settings

windowTime = 0.2;

minActiveTime = 0.75;
minRestTime = 1.0;

plotStart = 475;
plotDuration = 90;

zoomLongestActivation = true;
%% Adaptive threshold settings

adaptiveWindowTime = 30;
adaptiveUpdateTime = 0.25;

baselinePercentile = 20;
activityPercentile = 90;

highRatio = 0.35;
lowRatio = 0.25;
%% Find dataset

files = dir(fullfile(inputFolder, '**', ...
    'S1_E1_A1_reduced.mat'));

if isempty(files)
    error('No dataset files found.');
end

data = load(fullfile(files(1).folder, files(1).name));

emg = double(data.emg(:, channels));

t = (0:size(emg,1)-1)' / Fs;

%% Calculate individual moving RMS

windowSamples = round(windowTime * Fs);

flexorRMS = sqrt(movmean(emg(:,1).^2, windowSamples));

extensorRMS = sqrt(movmean(emg(:,2).^2, windowSamples));

% Store both channels in a matrix
rmsSignals = [flexorRMS, extensorRMS];

N = size(rmsSignals, 1);

%% Individual adaptive normalization

adaptiveWindow = round(adaptiveWindowTime * Fs);
updateSamples = round(adaptiveUpdateTime * Fs);

halfWindow = floor(adaptiveWindow / 2);

updateIdx = unique([1:updateSamples:N, N]);

normalizedRMS = zeros(N, 2);

baseline = zeros(N, 2);
activityLevel = zeros(N, 2);

for ch = 1:2

    localBaseline = zeros(size(updateIdx));
    localActivity = zeros(size(updateIdx));

    for i = 1:length(updateIdx)

        centerIdx = updateIdx(i);

        firstIdx = max(1, centerIdx - halfWindow);
        lastIdx = min(N, centerIdx + halfWindow);

        localWindow = rmsSignals(firstIdx:lastIdx, ch);

        localBaseline(i) = prctile(localWindow, ...
            baselinePercentile);

        localActivity(i) = prctile(localWindow, ...
            activityPercentile);

    end

    % Interpolate local signal levels
    baseline(:,ch) = interp1(updateIdx, ...
        localBaseline, (1:N)', 'linear');

    activityLevel(:,ch) = interp1(updateIdx, ...
        localActivity, (1:N)', 'linear');

    % Calculate local dynamic range
    signalRange = activityLevel(:,ch) - baseline(:,ch);

    % Prevent division by zero
    signalRange = max(signalRange, eps);

    % Normalize RMS independently
    normalizedRMS(:,ch) = ...
        (rmsSignals(:,ch) - baseline(:,ch)) ...
        ./ signalRange;

    % Remove negative values
    normalizedRMS(:,ch) = max(normalizedRMS(:,ch), 0);

end
%% Individual hysteresis detection

activeChannels = false(N, 2);

for ch = 1:2

    state = false;

    for i = 1:N

        if state == false

            % Rest -> Active
            if normalizedRMS(i,ch) > highRatio
                state = true;
            end

        else

            % Active -> Rest
            if normalizedRMS(i,ch) < lowRatio
                state = false;
            end

        end

        activeChannels(i,ch) = state;

    end

end

%% Remove short individual muscle activations

minChannelActiveSamples = ...
    round(minChannelActiveTime * Fs);

for ch = 1:2

    edges = diff([0; double(activeChannels(:,ch)); 0]);

    channelStart = find(edges == 1);
    channelEnd = find(edges == -1) - 1;

    for i = 1:length(channelStart)

        duration = channelEnd(i) - channelStart(i) + 1;

        if duration < minChannelActiveSamples

            activeChannels( ...
                channelStart(i):channelEnd(i), ch) = false;

        end

    end

end
%% Combine individual activity states

activeFlexor = activeChannels(:,1);
activeExtensor = activeChannels(:,2);

active = activeFlexor | activeExtensor;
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

%% Evaluate activity detection

reference = data.restimulus(:) ~= 0;

TP = sum(active & reference);
TN = sum(~active & ~reference);

FP = sum(active & ~reference);
FN = sum(~active & reference);

accuracy = (TP + TN) / N;

precision = TP / max(TP + FP, eps);
recall = TP / max(TP + FN, eps);

F1 = 2 * precision * recall / ...
     max(precision + recall, eps);

fprintf('\nActivity detection performance:\n');

fprintf('Accuracy:  %.2f %%\n', accuracy * 100);
fprintf('Precision: %.2f %%\n', precision * 100);
fprintf('Recall:    %.2f %%\n', recall * 100);
fprintf('F1-score:  %.2f %%\n', F1 * 100);
%% Visualize individual activity detection

figure('Name', 'EMG Activity Detection', ...
       'Color', 'w', ...
       'Position', [100 50 1400 950]);

%% Flexor EMG

subplot(7,1,1);
plot(t, emg(:,1), 'b');
title('Flexor digitorum');
ylabel('Amplitude');
ylim([-2e-4 2e-4]);
grid on;

%% Extensor EMG

subplot(7,1,2);
plot(t, emg(:,2), 'Color', [0.85 0.33 0.1]);
title('Extensor digitorum');
ylabel('Amplitude');
ylim([-2e-4 2e-4]);
grid on;

%% Normalized Flexor RMS

subplot(7,1,3);
plot(t, normalizedRMS(:,1), 'b');
hold on;

yline(highRatio, '--r');
yline(lowRatio, '--g');

title('Normalized Flexor RMS');
ylabel('RMS norm');
ylim([0 2]);
grid on;

%% Normalized Extensor RMS

subplot(7,1,4);
plot(t, normalizedRMS(:,2), ...
    'Color', [0.85 0.33 0.1]);
hold on;

yline(highRatio, '--r');
yline(lowRatio, '--g');

title('Normalized Extensor RMS');
ylabel('RMS norm');
ylim([0 2]);
grid on;

%% Individual activity

subplot(7,1,5);
stairs(t, double(activeFlexor), 'b');
hold on;

stairs(t, double(activeExtensor), ...
    'Color', [0.85 0.33 0.1]);

title('Individual muscle activity');
legend('Flexor', 'Extensor');
ylim([-0.1 1.1]);
grid on;

%% Combined activity

subplot(7,1,6);
stairs(t, active, 'LineWidth', 1.5);

title('Combined detected activity');
ylim([-0.1 1.1]);
yticks([0 1]);
yticklabels({'Rest', 'Active'});
grid on;

%% Reference activity

subplot(7,1,7);
stairs(t, data.restimulus ~= 0, 'LineWidth', 1.5);

title('NinaPro corrected activity label');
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

if zoomLongestActivation && ~isempty(startIdx)

    figure(1);
    xlim([max(0, startTime - 5), endTime + 5]);

end

%% Automatically scale individual RMS visualization

figure(1);

currentLimits = xlim;

visibleIdx = t >= currentLimits(1) & ...
             t <= currentLimits(2);

% Scale Flexor RMS
subplot(7,1,3);

maxFlexor = max(normalizedRMS(visibleIdx,1));

ylim([0 1.1 * max(maxFlexor, highRatio)]);

% Scale Extensor RMS
subplot(7,1,4);

maxExtensor = max(normalizedRMS(visibleIdx,2));

ylim([0 1.1 * max(maxExtensor, highRatio)]);