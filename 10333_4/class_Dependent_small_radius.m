% Load the data using dlmread
data = readtable('haberman.data', 'FileType', 'text', 'ReadVariableNames', false);

% Convert table to array if needed
data = table2array(data);

%normalazation of data
X_data = data(:, 1:end-1);
xmin=min(X_data,[],1);
xmax=max(X_data,[],1);
X_data=(X_data-repmat(xmin,[length(X_data) 1]))./(repmat(xmax,[length(X_data) 1])-repmat(xmin,[length(X_data) 1])); 
y=data(:, end);

data=[X_data,y]; %normalzide data now for x


%split data as 60-20-20

data1 = data(:, end);
C1 = cvpartition(data1, 'HoldOut', 0.4); %ensuring that the proportion of each class in the data1 is maintained in both sets.
trainIdx1 = C1.training;
remainingIdx = C1.test;

trnData = data(trainIdx1, :);      % 60% for training
remainingData = data(remainingIdx, :); % 40% for validation + testing

% Second partition: Split remaining 40% data into 50% validation and 50% testing (20% each of original data)
data2 = remainingData(:, end);
C2 = cvpartition(data2, 'HoldOut', 0.5);
valIdx = C2.test;
testIdx = C2.training;

valData = remainingData(valIdx, :);  % 20% for validation
testData = remainingData(testIdx, :); % 20% for testing

% Split the data into X (features) and Y (labels) for each set
X_trnData = trnData(:, 1:end-1);
Y_trnData = trnData(:, end);

X_valData = valData(:, 1:end-1);
Y_valData = valData(:, end);

X_testData = testData(:, 1:end-1);
Y_testData = testData(:, end);



class_labels = unique(trnData(:, end));  % Find unique class labels
num_classes = length(class_labels);  % Number of unique classes



radius = 0.2;  % Subtractive clustering radius

% Perform Subtractive Clustering for each class
for i = 1:num_classes
    class_idx = class_labels(i);  % Get the class label
    class_data = trnData(trnData(:, end) == class_idx, :);  % Get the data for this class
    
    % Perform subtractive clustering on this class
    [c, sig] = subclust(class_data, radius);
    % Debug: Print sizes of cluster centers and sigma values
    fprintf('Class %d: c size = [%d, %d], sig size = [%d, 1]\n', ...
        class_idx, size(c, 1), size(c, 2), length(sig));
    disp(c);
    disp('sig');
    disp(sig);
    % Store cluster centers and sigma values
    cluster_centers{i} = c;
    sigma_values{i} = sig;
end

disp(cluster_centers);



fis = sugfis;


num_inputs = size(trnData, 2) - 1;  % Subtract 1 because the last column is the output

% Create and add input variables dynamically
for i = 1:num_inputs
    input_name = ['in' num2str(i)];  % Dynamically generate the input name, e.g., 'in1', 'in2', ...
    fis = addInput(fis,[0,1],"Name",input_name);  % Add the input variable to the FIS
end

fis=addOutput(fis,[0,1],'Name','out');


for i = 1:num_inputs
    input_name = ['in' num2str(i)];  % Dynamic input name like 'in1', 'in2', ...
    for j = 1:num_classes
        centers = cluster_centers{j};  % Get cluster centers for class j
        sigma = sigma_values{j};       % Get sigma values for class j
        
        for k = 1:size(centers, 1)     % Iterate over each cluster
            center_value = centers(k, i);  % Get the center for input i in cluster k
            sigma_value = sigma(i);        % Get the sigma for input i
            
            % Add Gaussian membership function for input i
            fis = addMF(fis, input_name, "gaussmf", [sigma_value center_value]);
        end
    end
end

num_rules = sum(cellfun(@(x) size(x, 1), cluster_centers));
output_mf_names = cell(num_rules, 1);
for k = 1:num_rules
    output_mf_names{k} = ['outputMF' num2str(k)];
    output_value = k; % Placeholder value; modify as needed
    fis = addMF(fis,'out', 'constant', output_value);
end


%Add FIS Rule Base
ruleList=zeros(num_rules,size(trnData,2));
for i=1:size(ruleList,1)
    ruleList(i,:)=i;
end
ruleList=[ruleList ones(num_rules,2)];
fis=addrule(fis,ruleList);





numOutputs = length(fis.output);
% Loop through each output variable to set its type to singleton
for i = 1:numOutputs
    % Ensure that output membership function is 'constant'
    if ~isempty(fis.output(i).mf)
        for j = 1:length(fis.output(i).mf)
            fis.output(i).mf(j).type = 'constant';
        end
    end
end

%allagi output function opvz ziteitai

%train finaL MODEL
figure(1);
plotMFs(fis, size(trnData,2)-1); %size(trnData,2)-1 is the number of inputs to the system
sgtitle('Initial Fuzzy Sets');

[trainFis, trainError, ~, valFis, valError] = anfis(trnData, fis, [500 0 0.001 0.9 1.1], [], [X_valData,Y_valData]);


%plot after training
figure(2);
plotMFs(valFis,size(trnData,2)-1); %based on valFis to ensure that the model generalizes well to new data and is not overfitted to the training data
sgtitle('Final Fuzzy Sets');

% Plot learning curves
figure(3);
plot([trainError valError],'LineWidth',2); grid on;
xlabel('# of Iterations'); ylabel('Error');
legend('Training Error','Validation Error');
title('ANFIS Hybrid Training - Validation');


%metrics
Y_pred=evalfis(X_testData ,valFis);
Y_pred=round(Y_pred); %to convert these continuous values into discrete class labels


for i=1:length(Y_pred)
    if (Y_pred(i)<min(Y_testData))
        Y_pred(i)=min(Y_testData);
    elseif (Y_pred(i)>max(Y_testData))
            Y_pred(i)=max(Y_testData);
    end
end
%Clamp predictions if out of range


% Compute confusion matrix
C = confusionmat(Y_testData, Y_pred);

% Plot confusion matrix
figure(4);
confusionchart(C);
title('Error Matrix');

% Determine unique classes and number of samples
uniqueClasses = unique(Y_testData);
numClasses = length(uniqueClasses);
numOfSamples = length(Y_testData);

% Calculate Overall Accuracy (OA)
sumOfDiag = trace(C); % Sum of diagonal elements
OA = sumOfDiag / numOfSamples;

% Initialize Producer's Accuracy (PA) and User's Accuracy (UA) vectors
PA = zeros(numClasses, 1); % Producer's Accuracy
UA = zeros(numClasses, 1); % User's Accuracy

% Calculate PA and UA for each class
for i = 1:numClasses
    % True Positives (TP) for class i
    TP = C(i, i);
    
    % Total actual positives for class i (rows sum)
    totalActualPositives = sum(C(i, :));
    PA(i) = TP / totalActualPositives; % Producer's Accuracy for class i

    % Total predicted positives for class i (columns sum)
    totalPredictedPositives = sum(C(:, i));
    
    % Calculate User's Accuracy for class i
    if totalPredictedPositives > 0
        UA(i) = TP / totalPredictedPositives;
    else
        UA(i) = 0; % Handle case where no samples were predicted as class i
    end
end

% Display results
disp('Overall Accuracy:');
disp(OA);

disp('Producer''s Accuracy (PA):');
disp(PA);

disp('User''s Accuracy (UA):');
disp(UA);

trueC = sum(C, 2); % Sum of each row (actual class totals)
predictedC = sum(C, 1); % Sum of each column (predicted class totals)

% Expected Accuracy calculation
expectedAccuracy = sum(trueC .* predictedC') / (numOfSamples ^ 2);

% Compute Kappa Statistic (k)
k = (OA - expectedAccuracy) / (1 - expectedAccuracy);

% Display Kappa Statistic
disp(['Kappa Statistic (k): ', num2str(k)]);
%mallon ok 

function plotMFs(fis, num_in)
    for i = 1:num_in
        subplot(5, 2, i);
        plotmf(fis, 'input', i); % Plot membership functions for input i
        grid on; % Turn on the grid for better visualization
    end
end