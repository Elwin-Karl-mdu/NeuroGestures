function features = ExtractFeatures_diskussion(x, thresholdZC, thresholdSSC, fs)

    numChannels = size(x, 2);

    %% Generate all unique channel pairs

    pairs = nchoosek(1:numChannels, 2);
    numPairs = size(pairs, 1);

    %% Initialize pairwise features

    ratioMAV = zeros(1, numPairs);
    ratioWL = zeros(1, numPairs);
    sumDiffRMS = zeros(1, 2*numPairs);
    sumDiffWL = zeros(1, 2*numPairs);
    channelCorr = zeros(1, numPairs);

    %% Calculate features for each channel pair

    for p = 1:numPairs

        xPair = x(:, pairs(p,:));

        ratioMAV(p) = RatioMAV(xPair);
        ratioWL(p) = RatioWL(xPair);

        idx = 2*p-1 : 2*p;

        sumDiffRMS(idx) = SumDiffRMS(xPair);
        sumDiffWL(idx) = SumDiffWL(xPair);

        channelCorr(p) = ChannelCorr(xPair);

    end

    %% Combine all features

    features = [
        MAV(x), ...
        RMS(x), ...
        WL(x), ...
        ZC(x, thresholdZC), ...
        SSC(x, thresholdSSC), ...
        ratioMAV, ...
        ratioWL, ...
        LogVar(x), ...
        LogTotalEnergy(x), ...
        MNF(x, fs), ...
        MDF(x, fs), ...
        sumDiffRMS, ...
        sumDiffWL, ...
        channelCorr
    ];

end