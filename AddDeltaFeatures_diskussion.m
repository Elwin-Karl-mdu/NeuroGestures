function F_out = AddDeltaFeatures_diskussion(F, numChannels)

    %% Number of channel pairs

    n = numChannels;
    numPairs = n*(n-1)/2;

    %% Identify feature columns

    MAVcols = 1:n;

    WLcols = 2*n+1 : 3*n;

    RatioMAVcols = 5*n+1 : 5*n+numPairs;

    LogTotalEnergycol = 6*n+2*numPairs+1;

    %% Select columns for delta features

    deltaCols = [MAVcols, ...
                 WLcols, ...
                 RatioMAVcols, ...
                 LogTotalEnergycol];

    %% Calculate delta features

    F_sub = F(:, deltaCols);

    deltaF = [zeros(1, numel(deltaCols)); ...
              diff(F_sub, 1, 1)];

    %% Combine original and delta features

    F_out = [F, deltaF];

end