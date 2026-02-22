% Create a new Sugeno FIS
fis = sugfis('Name', 'TSK_Model4');

% Define the number of MFs for each input
numMFs = 3;

% Parameters for Gaussian MFs
inputMFsParams = [
    0.35, 2, 0;
    0.2, 1.2, 0.5;
    0.35, 2, 1
];

% Add 5 inputs
for i = 1:5
    % Add input variable with range [0 1]
    fis = addInput(fis, [0 1], 'Name', sprintf('input%d', i));
    
    % Add 3 Gaussian MFs for each input
    for j = 1:numMFs
        mfParams = inputMFsParams(j, :);
        mfName = sprintf('mf%d', j);
        fis = addMF(fis, sprintf('input%d', i), 'gaussmf', mfParams, 'Name', mfName);
    end
end

% Add output variable
fis = addOutput(fis, [100 150], 'Name', 'output');

% Define a constant increment value based on the output range
outputRange = [100 150];
increment = (outputRange(2) - outputRange(1)) / (243 - 1);

for i = 1:243
    % Define coefficients for linear function
    % These coefficients correspond to the terms c0, c1, c2, ..., c5 for each rule
    linearCoeffs = rand(1, 6); % Example coefficients: [c0, c1, c2, c3, c4, c5]
    
    % Add the linear MF with these coefficients
    fis = addMF(fis, 'output', 'linear', linearCoeffs, 'Name', sprintf('MF%d', i));
end

% Generate all possible combinations of input MFs
rules = cell(numMFs^5, 1);
index = 1;

for i1 = 1:numMFs
    for i2 = 1:numMFs
        for i3 = 1:numMFs
            for i4 = 1:numMFs
                for i5 = 1:numMFs
                    ruleIndex = (i1-1)*numMFs^4 + (i2-1)*numMFs^3 + (i3-1)*numMFs^2 + (i4-1)*numMFs + i5;
                    % Format the rule in the desired form
                    rules{index} = sprintf('%d %d %d %d %d, %d (1) : 1', i1, i2, i3, i4, i5, ruleIndex);
                    index = index + 1;
                end
            end
        end
    end
end

disp(rules);
% Add rules to the FIS

for k = 1:length(rules)
    ruleString = rules{k};
    fis = addRule(fis, ruleString);
end
writeFIS(fis, 'TSK_Model4.fis');

disp('FIS with 243 rules has been created and saved as TSK_Model_243Rules.fis');
