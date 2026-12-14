function [windows, labels, type] = Windowing(signal,Fs,Gesture, type)

% Settings for 10 predictions every second
Window_Duration = 0.2;
Overlap = 0.5;
Window_size = round(Window_Duration * Fs);
Step_size = round(Window_size * (1-Overlap));

Total_sample = size(signal,1);
Number_of_windows = floor((Total_sample - Window_size)/Step_size) + 1;
windows = cell(Number_of_windows,1);
%Live or not
    if nargin >=3
     labels = repmat(Gesture, Number_of_windows, 1);
    else
        labels = {};
    end

    if nargin >= 4

    else
        type = [];
    end

    for i = 1:Number_of_windows

        startIndex = (i - 1) * Step_size + 1;
        endIndex = startIndex + Window_size - 1;

        windows{i} = signal(startIndex:endIndex, :);

    end
end