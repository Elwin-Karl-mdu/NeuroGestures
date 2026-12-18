function [center0, scale0] = CalibrateNormalization(restFeatures, normMethod)

    if size(restFeatures, 1) < 2
        error('At least two rest windows are required.');
    end

    switch normMethod

        case 'meanstd'
            center0 = mean(restFeatures, 1);
            scale0 = std(restFeatures, 0, 1);

        case 'mad'
            center0 = median(restFeatures, 1);
            scale0 = 1.4826 * mad(restFeatures, 1, 1);

        otherwise
            error('Unknown normalization method.');

    end

    scale0(scale0 == 0 | isnan(scale0)) = 1;

end