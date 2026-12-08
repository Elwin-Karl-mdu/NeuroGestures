%% Segment selected EMG movements and resting periods
function [totalActive, totalRest] = segment_dataset(inputFolder, outputFolder)


%% Settings

Fs = 2000;
Movements = [1 2 5 6];
Repetitions = 6;
channels = [1 2];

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
    labels = data.stimulus(:);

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

        %% Save active repetitions

        for rep = 1:Repetitions

            signal = emg(startIdx(rep):endIdx(rep), :);

            label = movement;
            repetition = rep;

            filename = sprintf('%s_M%d_R%d.mat', ...
                subject, movement, rep);

            save(fullfile(movementFolder, filename), ...
                'signal', 'Fs', 'subject', ...
                'movement', 'repetition', 'label');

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

        %% Save resting periods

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

            signal = emg(idx, :);

            label = 0;
            restNumber = rest;

            filename = sprintf('%s_M%d_Rest%d.mat', ...
                subject, movement, rest);

            save(fullfile(movementFolder, filename), ...
                'signal', 'Fs', 'subject', ...
                'movement', 'restNumber', 'label');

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

end % End of function