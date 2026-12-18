%% Segment selected EMG movements and resting periods For Diskussion
function [totalActive, totalRest] = segment_dataset_diskussion(inputFolder, outputFolder)


%% Settings

Fs = 2000;
Movements = [1 2 5 6];
Repetitions = 6;
channels = 1:12;
rng(42);

%% Find all reduced dataset files

files = dir(fullfile(inputFolder, '**', ...
    '*_E1_A1_reduced.mat'));

if isempty(files)
    error('No dataset files found.');
end

fprintf('Found %d subjects\n', length(files));

totalActive = 0;
totalRest = 0;

%% Process all subjects

for fileIdx = 1:length(files)

    data = load(fullfile(files(fileIdx).folder, ...
        files(fileIdx).name));

    emg = double(data.emg(:, channels));
    labels = data.restimulus(:);

    N = size(emg, 1);

    if length(labels) ~= N
        error('EMG and stimulus length mismatch.');
    end

    % Extract subject name from filename
    subject = regexp(files(fileIdx).name, ...
        '^S\d+', 'match', 'once');

    fprintf('\nProcessing %s\n', subject);

    %% Process selected movements

    for movement = Movements

        movementFolder = fullfile(outputFolder, ...
            subject, sprintf('M%d', movement));

        if ~exist(movementFolder, 'dir')
            mkdir(movementFolder);
        end

        %% Find active repetitions

        active = labels == movement;

        edges = diff([0; double(active); 0]);

        startIdx = find(edges == 1);
        endIdx = find(edges == -1) - 1;

        numDetected = length(startIdx);

        fprintf('Movement %d: %d repetitions\n', ...
            movement, numDetected);

        if numDetected ~= Repetitions
            warning('Unexpected repetition count');
            continue;
        end

        %% Assign types to active repetitions

        activeTypes = createSplitTypes(Repetitions);

        %% Save active repetitions

        for rep = 1:Repetitions
            startSample = startIdx(rep);
            endSample = endIdx(rep);
            signal = emg(startSample:endSample, :);

            label = movement;
            repetition = rep;
            type = activeTypes(rep);

            filename = sprintf('%s_M%d_R%d.mat', ...
                subject, movement, rep);

            save(fullfile(movementFolder, filename), ...
                'signal', 'Fs', 'subject', ...
                'movement', 'repetition', 'label','type','startSample', 'endSample');

            totalActive = totalActive + 1;

        end

        %% Find resting periods

        % Rest before first repetition
        firstRestStart = startIdx(1);

        while firstRestStart > 1 && ...
                labels(firstRestStart - 1) == 0

            firstRestStart = firstRestStart - 1;

        end

        % Rest after last repetition
        lastRestEnd = endIdx(end);

        while lastRestEnd < N && ...
                labels(lastRestEnd + 1) == 0

            lastRestEnd = lastRestEnd + 1;

        end

        % Start and end of all seven resting periods
        restStart = [firstRestStart; endIdx + 1];
        restEnd = [startIdx - 1; lastRestEnd];

        %% Identify valid resting periods

        validRestNumbers = [];

        for rest = 1:Repetitions + 1

            % Skip duplicate resting periods
            if (movement == 2 || movement == 6) && rest == 1
                continue;
            end

            idx = restStart(rest):restEnd(rest);

            if isempty(idx) || any(labels(idx) ~= 0)
                warning('Invalid rest period: %s M%d Rest%d', ...
                    subject, movement, rest);
                continue;
            end

            validRestNumbers(end + 1) = rest;

        end

        %% Assign types to valid resting periods

        restTypes = createSplitTypes(length(validRestNumbers));

        %% Save resting periods
        for restIdx = 1:length(validRestNumbers)

            rest = validRestNumbers(restIdx);

            idx = restStart(rest):restEnd(rest);
            startSample = idx(1);
            endSample = idx(end);
            signal = emg(idx, :);

            label = 0;
            restNumber = rest;
            type = restTypes(restIdx);

            filename = sprintf('%s_M%d_Rest%d.mat', ...
                subject, movement, rest);

            save(fullfile(movementFolder, filename), ...
                'signal', 'Fs', 'subject', ...
                'movement', 'restNumber', 'label', 'type','startSample','endSample');

            totalRest = totalRest + 1;

        end

    end

end

%% Verify segmentation

expectedActive = length(files) * ...
    length(Movements) * Repetitions;

expectedRest = length(files) * ...
    (length(Movements) * (Repetitions + 1) - 2);

fprintf('\n--- Segmentation summary ---\n');

fprintf('Subjects: %d\n', length(files));

fprintf('Expected active segments: %d\n', expectedActive);
fprintf('Saved active segments: %d\n', totalActive);

fprintf('Expected rest segments: %d\n', expectedRest);
fprintf('Saved rest segments: %d\n', totalRest);

fprintf('Total saved files: %d\n', ...
    totalActive + totalRest);

if totalActive == expectedActive && ...
        totalRest == expectedRest && length(files) == 40

    fprintf('SUCCESS: All segments extracted!\n');

else

    warning('Some segments are missing or subject count differs.');

end

if totalActive == expectedActive && ...
        totalRest == expectedRest && length(files) == 40

    fprintf('SUCCESS: All segments extracted!\n');

else

    warning('Some segments are missing or subject count differs.');

end

end % End of 

%% Helper function: Assign Training, Validation and Test

function types = createSplitTypes(numSegments)

    types = strings(numSegments, 1);

    if numSegments == 0
        return;
    end

    % Calculate number of segments in each dataset
    if numSegments >= 3

        numValidation = max(1, round(0.15 * numSegments));
        numTest = max(1, round(0.15 * numSegments));
        numTraining = numSegments - numValidation - numTest;

    else

        numTraining = numSegments;
        numValidation = 0;
        numTest = 0;

    end

    % Randomize segment order
    randomOrder = randperm(numSegments);

    % Assign Training
    trainingIdx = randomOrder(1:numTraining);
    types(trainingIdx) = "Training";

    % Assign Validation
    validationIdx = randomOrder(numTraining + 1 : ...
        numTraining + numValidation);
    types(validationIdx) = "Validation";

    % Assign Test
    testIdx = randomOrder(numTraining + numValidation + 1 : end);
    types(testIdx) = "Test";

end