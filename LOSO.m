function LOSO(allFeatures, allLabels, allSubjects)
%% LOSO testing

subjects = unique(allSubjects);
numSubjects = length(subjects);

classNames = categories(categorical(string(allLabels)));

allPredictions = strings(length(allLabels), 1);
subjectAccuracy = zeros(numSubjects, 1);

fprintf('\n--- LOSO Cross-Validation ---\n');
allImportance = zeros(numSubjects, size(allFeatures, 2));
normFeatures = zeros(size(allFeatures));
for s = 1:numSubjects

    % Select test subject
    testMask = allSubjects == subjects(s);

    % All other subjects are used for training
    trainMask = ~testMask;

    trainFeatures = allFeatures(trainMask, :);
    trainLabels = categorical(allLabels(trainMask));

    testFeatures = allFeatures(testMask, :);
    testLabels = categorical(string(allLabels(testMask)), classNames);
    
    % Hjälpfunktion eller block inne i din LOSO-loop:
    % Anta att '0' / 0 motsvarar viloklassen x0
    restMaskAll = strcmp(string(allLabels), "0");

    
    subjList = unique(allSubjects);

    for i = 1:length(subjList)
        sMask = allSubjects == subjList(i);
        sRestMask = sMask & restMaskAll;

        if sum(sRestMask) < 2
            error('För få vilofönster (klass 0) för försöksperson %s.', subjList(i));
        end

        mu0 = mean(allFeatures(sRestMask, :), 1);
        sigma0 = std(allFeatures(sRestMask, :), 0, 1);
        sigma0(sigma0 == 0) = 1; % Undvik division med noll

        normFeatures(sMask, :) = (allFeatures(sMask, :) - mu0) ./ sigma0;
    end

    % Därefter delar du upp normFeatures med trainMask och testMask som tidigare:
    trainFeatures = normFeatures(trainMask, :);
    testFeatures  = normFeatures(testMask, :);
    % Train Random Forest
    model = TreeBagger(100, trainFeatures, trainLabels, ...
    'Method', 'classification', ...
    'OOBPrediction', 'on', ...
    'OOBPredictorImportance', 'on');
    % Feature importance
    importance = model.OOBPermutedPredictorDeltaError;
    allImportance(s, :) = importance;
    % Predict held-out subject
    predicted = predict(model, testFeatures);
    predicted = categorical(string(predicted), classNames);

    % Calculate accuracy for this subject
    accuracy = mean(predicted == testLabels) * 100;
    subjectAccuracy(s) = accuracy;

    allPredictions(testMask) = string(predicted);

    fprintf('%s: Accuracy = %.2f %%\n', ...
        subjects(s), accuracy);

end

%% Overall LOSO results
% Average feature importance across all subjects
meanImportance = mean(allImportance, 1);

figure;
bar(meanImportance);
xlabel('Feature Number');
ylabel('Feature Importance');
title('Average Feature Importance Across Subjects');
xticks(1:size(allFeatures, 2));
grid on;

disp('Average Feature Importance:');
disp(meanImportance);

trueLabels = categorical(string(allLabels), classNames);
predictedLabels = categorical(allPredictions, classNames);

overallAccuracy = mean(predictedLabels == trueLabels) * 100;
averageSubjectAccuracy = mean(subjectAccuracy);

confusionMatrix = confusionmat(trueLabels, predictedLabels, ...
    'Order', classNames);

fprintf('\n--- Overall LOSO Results ---\n');

fprintf('Overall Accuracy: %.2f %%\n', overallAccuracy);
fprintf('Average Subject Accuracy: %.2f %%\n', ...
    averageSubjectAccuracy);

disp('Confusion Matrix:');
disp(array2table(confusionMatrix, ...
    'VariableNames', matlab.lang.makeValidName(classNames), ...
    'RowNames', matlab.lang.makeValidName(classNames)));