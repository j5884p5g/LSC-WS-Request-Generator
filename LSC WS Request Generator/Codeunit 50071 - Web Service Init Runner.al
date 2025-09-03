codeunit 50071 "Web Service Init Runner"
{
    var
        ServiceNameGlobal: Text;

    trigger OnRun()
    begin
        InitializeWebService(ServiceNameGlobal);
    end;

    procedure SetServiceName(ServiceName: Text)
    begin
        ServiceNameGlobal := ServiceName;
    end;

    local procedure InitializeWebService(ServiceName: Text)
    var
        LSCWebRequestFunctions: Codeunit "LSC Web Request Functions";
    begin
        // Call the LSC Web Request Function
        // This can now safely write to database and handle DELETE operations
        LSCWebRequestFunctions.InitRequest20(ServiceName, 1);

        // Additional initialization logic can go here
        // This codeunit can freely modify database records without TryFunction limitations
    end;
}
