%NOTE: IT ONLY TESTS S1_E1_A1 RIGHT NOW
clear;
clc;
close all;

%% 1. Load NinaPro dataset

load(fullfile('Reduced_dataset', 'S1_E1_A1_reduced.mat'));

% Prepare EMG data (taken directly from the NinaPro dataset)
fs = double(Fs);
rawEMG = double(emg);

%% 2. Filter EMG signals

% Causal filtering (used for training and real-time)
[causalEMG, filterState] = filterEMG(rawEMG, fs, [], "realtime");

% Zero-phase filtering (comparison only)
[zeroPhaseEMG, ~] = filterEMG(rawEMG, fs, [], "offline");

%ABOVE IS THE FILE WITHOUT PLOTS
%-----------------------------------------------------------------------------------------------------------------------------

%% 3. Compare filtering methods in time domain

numSamples = min(round(fs), size(rawEMG, 1));
t = (0:numSamples-1)/fs;

figure('Name', 'EMG Filtering Comparison');

for ch = 1:size(rawEMG, 2)

    % Raw vs Causal
    subplot(2, 2, (ch-1)*2 + 1);

    plot(t, rawEMG(1:numSamples, ch));
    hold on;
    plot(t, causalEMG(1:numSamples, ch));

    title(['Channel ', num2str(ch), ' - Causal Filtering']);
    xlabel('Time (seconds)');
    ylabel('Amplitude');

    legend('Raw', 'Causal');
    grid on;


    % Raw vs Zero-phase
    subplot(2, 2, (ch-1)*2 + 2);

    plot(t, rawEMG(1:numSamples, ch));
    hold on;
    plot(t, zeroPhaseEMG(1:numSamples, ch));

    title(['Channel ', num2str(ch), ' - Zero-phase Filtering']);
    xlabel('Time (seconds)');
    ylabel('Amplitude');

    legend('Raw', 'Zero-phase');
    grid on;

end


%% 4. Compare frequency spectra (PSD)

figure('Name', 'EMG Frequency Spectrum');

for ch = 1:size(rawEMG, 2)

    [Praw, f] = pwelch(rawEMG(:,ch), 4000, 2000, 8192, fs);

    [Pcausal, ~] = pwelch(causalEMG(:,ch), 4000, 2000, 8192, fs);

    [Pzero, ~] = pwelch(zeroPhaseEMG(:,ch), 4000, 2000, 8192, fs);

    subplot(2,1,ch);

    plot(f, 10*log10(Praw));
    hold on;
    plot(f, 10*log10(Pcausal));
    plot(f, 10*log10(Pzero));

    xlim([0 600]);

    title(['Channel ', num2str(ch), ' - Frequency Spectrum']);
    xlabel('Frequency (Hz)');
    ylabel('Power/Frequency (dB/Hz)');

    legend('Raw', 'Causal', 'Zero-phase');
    grid on;

end
