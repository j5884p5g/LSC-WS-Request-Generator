pageextension 50070 "LSC Web Requests Ext" extends "LSC Web Requests" // You may need to adjust this page ID
{
    actions
    {
        addlast(Processing)
        {
            action("Initialize All With Retry")
            {
                ApplicationArea = All;
                Caption = 'Initialize All With Retry';
                Image = Start;
                ToolTip = 'Initialize all web services with fault-tolerant retry logic';
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;

                trigger OnAction()
                var
                    FaultTolerantWSInit: Codeunit "Fault Tolerant WS Init";
                begin
                    if Confirm('This will initialize all web services with retry logic. Continue?', true) then
                        FaultTolerantWSInit.InitializeAllWebServicesWithRetry();
                end;
            }
        }
    }
}
