
function features = ExtractFeatures(x, kZC, kSSC, fs)

% EXTRACTFEATURES
% Extracts 24 EMG features from a two-channel window.
%
% Feature order:
%  1-2:   MAV1, MAV2
%  3-4:   RMS1, RMS2
%  5-6:   WL1, WL2
%  7-8:   ZC1, ZC2
%  9-10:  SSC1, SSC2
%  11:    ChannelCorr
%  12:    LogTotalEnergy
%  13-14: LogVar1, LogVar2
%  15-16: MDF1, MDF2
%  17-18: MNF1, MNF2
%  19:    RatioMAV
%  20:    RatioWL
%  21-22: SumDiffRMS (Sum, Difference)
%  23-24: SumDiffWL (Sum, Difference)
%
% Inputs:
%   x     - EMG window (samples x 2 channels)
%   kZC   - ZC threshold coefficient
%   kSSC  - SSC threshold coefficient
%   fs    - Sampling frequency in Hz

    %% Validate input

    if size(x, 2) ~= 2
        error('Expected exactly two EMG channels.');
    end

    if nargin < 4 || isempty(fs)
        error('Sampling frequency fs must be provided.');
    end

    if ~isscalar(fs) || ~isfinite(fs) || fs <= 0
        error('fs must be a positive finite scalar.');
    end

    %% Existing features

    % Amplitude-related features
    mav = MAV(x);
    rmsFeature = RMS(x);
    wl = WL(x);

    % Adaptive thresholds, calculated independently per channel
    windowRMS = sqrt(mean(x.^2, 1));

    thresholdZC = kZC .* windowRMS;
    thresholdSSC = kSSC .* windowRMS;

    % Crossing-related features
    zc = ZC(x, thresholdZC);
    ssc = SSC(x, thresholdSSC);

    %% New features

    % Channel correlation
    channelCorr = ChannelCorr(x);

    % Log total energy
    logTotalEnergy = LogTotalEnergy(x);

    % Log variance per channel
    logVariance = LogVar(x);

    % Median frequency per channel
    mdf = MDF(x, fs);

    % Mean frequency per channel
    mnf = MNF(x, fs);

    % Relative channel features
    ratioMAV = RatioMAV(x);
    ratioWL = RatioWL(x);

    % Sum and difference features
    sumDiffRMS = SumDiffRMS(x);
    sumDiffWL = SumDiffWL(x);

    %% Assemble final feature vector

    features = [ ...
        mav, ...
        rmsFeature, ...
        wl, ...
        zc, ...
        ssc, ...
        channelCorr, ...
        logTotalEnergy, ...
        logVariance, ...
        mdf, ...
        mnf, ...
        ratioMAV, ...
        ratioWL, ...
        sumDiffRMS, ...
        sumDiffWL ...
    ];

end

