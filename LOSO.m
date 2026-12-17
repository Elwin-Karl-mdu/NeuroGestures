function LOSO(allFeatures, allLabels, allSubjects, fs, varargin)
%% Fast LOSO with normalization, soft class cost, tree settings, majority voting,
%  edge trimming, rest threshold, and optional final model export.

totalTimer = tic;

if nargin < 4 || isempty(fs)
    fs = 2000;
end

p = inputParser;
addParameter(p, 'NormMethod', 'meanstd', @(x) any(validatestring(x, {'meanstd', 'mad'})));
addParameter(p, 'CostPower', 0, @(x) isnumeric(x) && isscalar(x) && x >= 0);
addParameter(p, 'NumTrees', 100, @(x) isnumeric(x) && isscalar(x) && x >= 1);
addParameter(p, 'MinLeafSize', 10, @(x) isnumeric(x) && isscalar(x) && x >= 1);
addParameter(p, 'ComputeImportance', false, @(x) islogical(x) || (isnumeric(x) && isscalar(x)));
addParameter(p, 'MaxSubjects', inf, @(x) isnumeric(x) && isscalar(x) && x >= 1);
addParameter(p, 'VoteWindow', 3, @(x) isnumeric(x) && isscalar(x) && x >= 1);
addParameter(p, 'TrimEdges', 2, @(x) isnumeric(x) && isscalar(x) && x >= 0);
addParameter(p, 'RestThreshold', 0, @(x) isnumeric(x) && isscalar(x) && x >= 0 && x <= 1);
addParameter(p, 'SaveFinalModel', '', @(x) ischar(x) || isstring(x));
addParameter(p, 'ThresholdZC', 0.01, @(x) isnumeric(x) && isscalar(x));
addParameter(p, 'ThresholdSSC', 0.01, @(x) isnumeric(x) && isscalar(x));
parse(p, varargin{:});

normMethod        = validatestring(p.Results.NormMethod, {'meanstd', 'mad'});
costPower         = p.Results.CostPower;
numTrees          = p.Results.NumTrees;
minLeafSize       = p.Results.MinLeafSize;
computeImportance = logical(p.Results.ComputeImportance);
maxSubjects       = p.Results.MaxSubjects;
voteWindow        = round(p.Results.VoteWindow);
trimEdges         = round(p.Results.TrimEdges);
restThreshold     = p.Results.RestThreshold;
saveFinalModel    = char(p.Results.SaveFinalModel);
thresholdZC       = p.Results.ThresholdZC;
thresholdSSC      = p.Results.ThresholdSSC;

allSubjectsStr = string(allSubjects);
allLabelsStr   = string(allLabels);

subjects = unique(allSubjectsStr);
if isfinite(maxSubjects) && maxSubjects < numel(subjects)
    subjects = subjects(1:maxSubjects);
end

activeMask = ismember(allSubjectsStr, subjects);
X_sub      = allFeatures(activeMask, :);
y_sub      = allLabelsStr(activeMask);
s_sub      = allSubjectsStr(activeMask);

numSubjects = numel(subjects);
numFeatures = size(X_sub, 2);

classNames  = categories(categorical(y_sub));
numClasses  = numel(classNames);
restMaskAll = strcmp(y_sub, "0");
restColIdx  = find(strcmp(classNames, "0"), 1);

%% Normalize each subject against their own rest class (label 0)
normFeatures = zeros(size(X_sub));

for i = 1:numSubjects
    sMask     = strcmp(s_sub, subjects(i));
    sRestMask = sMask & restMaskAll;

    if sum(sRestMask) < 2
        error('För få vilofönster (klass 0) för försöksperson %s.', subjects(i));
    end

    X_rest = X_sub(sRestMask, :);

    switch normMethod
        case 'meanstd'
            center0 = mean(X_rest, 1);
            scale0  = std(X_rest, 0, 1);
        case 'mad'
            center0 = median(X_rest, 1);
            scale0  = 1.4826 * mad(X_rest, 1, 1);
    end

    scale0(scale0 == 0 | isnan(scale0)) = 1;
    normFeatures(sMask, :) = (X_sub(sMask, :) - center0) ./ scale0;
end

%% Build per-subject transition-trimmed mask (used only in training folds)
keepInTrainMask = true(numel(y_sub), 1);
if trimEdges > 0
    for i = 1:numSubjects
        idxList = find(strcmp(s_sub, subjects(i)));
        if isempty(idxList)
            continue;
        end
        lblSeq = y_sub(idxList);
        nSeq   = numel(lblSeq);

        changePts = [1; find(lblSeq(2:end) ~= lblSeq(1:end-1)) + 1; nSeq + 1];
        for b = 1:(numel(changePts) - 1)
            bStart = changePts(b);
            bEnd   = changePts(b + 1) - 1;
            bLen   = bEnd - bStart + 1;

            if bLen > 2 * trimEdges
                trimStart = bStart:(bStart + trimEdges - 1);
                trimEnd   = (bEnd - trimEdges + 1):bEnd;
                keepInTrainMask(idxList([trimStart, trimEnd])) = false;
            else
                keepInTrainMask(idxList(bStart:bEnd)) = false;
            end
        end
    end
end

allRawPredictions  = strings(numel(y_sub), 1);
allVotePredictions = strings(numel(y_sub), 1);
subjectRawAcc      = zeros(numSubjects, 1);
subjectVoteAcc     = zeros(numSubjects, 1);

if computeImportance
    allImportance = zeros(numSubjects, numFeatures);
else
    allImportance = [];
end

fprintf('\n--- LOSO Cross-Validation (Fs: %d Hz | Features: %d | Norm: %s | CostPower: %.2f | Trees: %d | Leaf: %d | Vote: %d | Trim: %d | RestTh: %.2f) ---\n', ...
    fs, numFeatures, normMethod, costPower, numTrees, minLeafSize, voteWindow, trimEdges, restThreshold);

for s = 1:numSubjects
    foldTimer = tic;

    testMask  = strcmp(s_sub, subjects(s));
    trainMask = (~testMask) & keepInTrainMask;

    trainFeatures = normFeatures(trainMask, :);
    trainLabels   = categorical(y_sub(trainMask), classNames);

    testFeatures  = normFeatures(testMask, :);
    testLabels    = categorical(y_sub(testMask), classNames);

    impFlag = 'off';
    if computeImportance
        impFlag = 'on';
    end

    if costPower > 0
        counts = countcats(trainLabels);
        counts(counts == 0) = 1;
        w = (sum(counts) ./ counts) .^ costPower;
        w = w / mean(w);

        costMat = ones(numClasses, numClasses);
        for r = 1:numClasses
            costMat(r, :) = w(r);
            costMat(r, r) = 0;
        end

        model = TreeBagger(numTrees, trainFeatures, trainLabels, ...
            'Method', 'classification', ...
            'Cost', costMat, ...
            'MinLeafSize', minLeafSize, ...
            'OOBPrediction', 'off', ...
            'OOBPredictorImportance', impFlag);
    else
        model = TreeBagger(numTrees, trainFeatures, trainLabels, ...
            'Method', 'classification', ...
            'MinLeafSize', minLeafSize, ...
            'OOBPrediction', 'off', ...
            'OOBPredictorImportance', impFlag);
    end

    if computeImportance
        allImportance(s, :) = model.OOBPermutedPredictorDeltaError;
    end

    [~, scores] = predict(model, testFeatures);

    % Apply rest probability threshold if enabled
    if restThreshold > 0 && ~isempty(restColIdx)
        activeCols = setdiff(1:numClasses, restColIdx);
        [~, bestActiveRel] = max(scores(:, activeCols), [], 2);
        predIdx = activeCols(bestActiveRel)';

        isRest = scores(:, restColIdx) >= restThreshold;
        predIdx(isRest) = restColIdx;
    else
        [~, predIdx] = max(scores, [], 2);
    end

    predicted = categorical(classNames(predIdx), classNames);

    % Causal rolling majority vote
    voted = predicted;
    if voteWindow > 1
        votedIdx = predIdx;
        for wIdx = 2:numel(predIdx)
            startIdx = max(1, wIdx - voteWindow + 1);
            winSlice = predIdx(startIdx:wIdx);
            votedIdx(wIdx) = mode(winSlice);
        end
        voted = categorical(classNames(votedIdx), classNames);
    end

    rawAcc  = mean(predicted == testLabels) * 100;
    voteAcc = mean(voted == testLabels) * 100;

    subjectRawAcc(s)  = rawAcc;
    subjectVoteAcc(s) = voteAcc;

    allRawPredictions(testMask)  = string(predicted);
    allVotePredictions(testMask) = string(voted);

    fprintf('%s: Raw = %.2f %% | Voted(%d) = %.2f %% (%.1f s)\n', ...
        subjects(s), rawAcc, voteWindow, voteAcc, toc(foldTimer));
end

%% Overall LOSO results
if computeImportance
    meanImportance = mean(allImportance, 1);

    figure;
    bar(meanImportance);
    xlabel('Feature Number');
    ylabel('Feature Importance');
    title(sprintf('Average Feature Importance (%d features, %s)', numFeatures, normMethod));
    xticks(1:numFeatures);
    grid on;
end

trueLabels     = categorical(y_sub, classNames);
rawPredLabels  = categorical(allRawPredictions, classNames);
votePredLabels = categorical(allVotePredictions, classNames);

rawOverallAcc  = mean(rawPredLabels == trueLabels) * 100;
voteOverallAcc = mean(votePredLabels == trueLabels) * 100;

confusionMatrix = confusionmat(trueLabels, votePredLabels, 'Order', classNames);

recalls = zeros(numClasses, 1);
for c = 1:numClasses
    rowSum = sum(confusionMatrix(c, :));
    if rowSum > 0
        recalls(c) = (confusionMatrix(c, c) / rowSum) * 100;
    else
        recalls(c) = 0;
    end
end
balancedAccuracy = mean(recalls);

fprintf('\n--- Overall LOSO Results (Total time: %.1f s) ---\n', toc(totalTimer));
fprintf('Raw Overall Accuracy:            %.2f %%\n', rawOverallAcc);
fprintf('Voted(%d) Overall Accuracy:       %.2f %%\n', voteWindow, voteOverallAcc);
fprintf('Voted(%d) Avg Subject Accuracy:   %.2f %%\n', voteWindow, mean(subjectVoteAcc));
fprintf('Voted(%d) Balanced Accuracy:      %.2f %%\n', voteWindow, balancedAccuracy);

for c = 1:numClasses
    fprintf('Recall (%s): %.2f %%\n', string(classNames(c)), recalls(c));
end

disp('Confusion Matrix (After Majority Vote):');
disp(array2table(confusionMatrix, ...
    'VariableNames', matlab.lang.makeValidName(classNames), ...
    'RowNames', matlab.lang.makeValidName(classNames)));

%% Träna och spara slutmodell på ALLA försökspersoner om SaveFinalModel anges
if ~isempty(saveFinalModel)
    finalTimer = tic;
    fprintf('\nTränar och sparar slutmodell på alla %d försökspersoner till "%s"...\n', ...
        numSubjects, saveFinalModel);

    finalX = normFeatures(keepInTrainMask, :);
    finalY = categorical(y_sub(keepInTrainMask), classNames);

    finalClassifier = TreeBagger(numTrees, finalX, finalY, ...
        'Method', 'classification', ...
        'MinLeafSize', minLeafSize, ...
        'OOBPrediction', 'off');

    nyq = fs / 2;
    highCut = min(450, 0.9 * nyq);
    [filtB, filtA] = butter(4, [20, highCut] / nyq, 'bandpass');

    modelStruct = struct();
    modelStruct.classifier   = finalClassifier;
    modelStruct.classNames   = classNames;
    modelStruct.normMethod   = normMethod;
    modelStruct.numFeatures  = numFeatures;
    modelStruct.fs           = fs;
    modelStruct.thresholdZC  = thresholdZC;
    modelStruct.thresholdSSC = thresholdSSC;
    modelStruct.filtB        = filtB;
    modelStruct.filtA        = filtA;
    modelStruct.deltaCols    = [1, 2, 5, 6, 11, 15];

    save(saveFinalModel, 'modelStruct', '-v7.3');
    fprintf('Slutmodell sparad på %.1f s!\n', toc(finalTimer));
end

end