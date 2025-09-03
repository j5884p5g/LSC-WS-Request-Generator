codeunit 50070 "Fault Tolerant WS Init"
{
    trigger OnRun()
    begin
        InitializeAllWebServicesWithRetry();
    end;

    procedure InitializeAllWebServicesWithRetry()
    var
        WebServiceList: List of [Text];
        CurrentWebServiceName: Text;
        i: Integer;
        RetryCount: Integer;
        Success: Boolean;
        Window: Dialog;
        ProgressMsg: Label 'Initializing web services...\\Processing: #1############\\Attempt: #2############\\Progress: #3############', Comment = '%1 = Processing, %2 = Attempt, %3 = Progress';
        RetryAttemptLbl: Label 'Retry %1', Comment = '%1 = Retry count';
        InitialAttempLbl: Label 'Initial attempt';
        SuccessLbl: Label 'SUCCESS';
        TimeoutLbl: Label 'TIMEOUT - Aborting all services';
        ProcessAbortedErr: Label 'Web service initialization aborted due to timeout.';
        OperationTimeout: Integer;
        StartTime: DateTime;
        CurrentTime: DateTime;
        TimeElapsed: Duration;
        ProcessAborted: Boolean;
    begin
        OperationTimeout := 30; // Maximum 30 minutes per web service
        ProcessAborted := false;

        // Get all web services for subscription (FunctionToPerform = 1)
        GetServerWebServiceList(WebServiceList, 1);

        if WebServiceList.Count() = 0 then begin
            Message('No web services found for subscription.');
            exit;
        end;

        // Open progress dialog
        Window.Open(ProgressMsg);

        for i := 1 to WebServiceList.Count() do begin
            CurrentWebServiceName := WebServiceList.Get(i);
            Success := false;
            RetryCount := 0;
            StartTime := CurrentDateTime();

            // Update progress dialog
            Window.Update(1, CurrentWebServiceName);
            Window.Update(2, InitialAttempLbl);
            Window.Update(3, StrSubstNo('%1/%2', i, WebServiceList.Count()));

            // Retry loop for fault tolerance - keep trying until successful or timeout
            while not Success do begin
                // Check for timeout
                CurrentTime := CurrentDateTime();
                TimeElapsed := CurrentTime - StartTime;

                if TimeElapsed >= (OperationTimeout * 60 * 1000) then begin
                    Window.Update(2, TimeoutLbl);
                    Sleep(3000); // Show timeout message for 3 seconds
                    ProcessAborted := true;
                    break; // Exit retry loop and abort entire process
                end;

                if RetryCount > 0 then begin
                    // Exponential backoff: 1s, 2s, 4s, 8s, 16s, then 30s
                    Sleep(GetBackoffDelay(RetryCount));
                    Window.Update(2, StrSubstNo(RetryAttemptLbl, RetryCount + 1));
                end;

                Success := TryInitializeWebService(CurrentWebServiceName);

                if not Success then
                    RetryCount += 1;
            end;

            if Success then begin
                Window.Update(2, SuccessLbl);
                // Brief pause to show success status
                Sleep(1000);
            end else
                // If we got here due to timeout, abort the process
                if ProcessAborted then
                    Error(ProcessAbortedErr);
        end;

        // Close progress dialog
        Window.Close();

        Message('Web service initialization completed successfully');
    end;

    local procedure TryInitializeWebService(CurrentWebServiceName: Text): Boolean
    var
        WebServiceInitCU: Codeunit "Web Service Init Runner";
        Success: Boolean;
    begin
        Success := false;

        // Set the service name before running the codeunit
        WebServiceInitCU.SetServiceName(CurrentWebServiceName);

        // Run the codeunit (cannot pass parameters directly)
        if WebServiceInitCU.Run() then
            Success := true;

        exit(Success);
    end;

    local procedure GetServerWebServiceList(var FinalList: List of [Text]; FunctionToPerform: Integer)
    var
        TextList: List of [Text];
        ServicesXML: Text;
        WSName: Text;
    begin
        ServicesXML := GetServiceXML();
        TextList := Enum::"LSC Web Services".Names();
        foreach WSName in TextList do begin
            if ServicesXML.Contains(WSName) or (FunctionToPerform = 0) then
                FinalList.Add(WSName);
        end;
    end;

    local procedure GetServiceXML() ReturnXML: Text
    var
        HttpWrapper: Codeunit "LSC Http Wrapper";
        WebServiceSetup: Record "LSC Web Service Setup";
    begin
        WebServiceSetup.Get;

        HttpWrapper.ClearVars();
        HttpWrapper.SetCredentials(WebServiceSetup.Username, WebServiceSetup.Password, WebServiceSetup.Domain, WebServiceSetup."Http AuthType");
        HttpWrapper.Init(WebServiceSetup.GetServiceURI(), 'Get');
        HttpWrapper.ContentType('application/xml');
        HttpWrapper.SetFlag(HttpWrapper.Flag::ThrowOnError);
        HttpWrapper.Send();

        ReturnXML := HttpWrapper.ResponseText;
    end;

    local procedure GetBackoffDelay(RetryCount: Integer): Integer
    var
        DelayMs: Integer;
        MaxDelayMs: Integer;
    begin
        MaxDelayMs := 30000; // Maximum 30 seconds delay

        // Exponential backoff: 1s, 2s, 4s, 8s, 16s, then 30s
        DelayMs := Power(2, RetryCount - 1) * 1000;

        // Cap the delay at maximum
        if DelayMs > MaxDelayMs then
            DelayMs := MaxDelayMs;

        exit(DelayMs);
    end;
}
