codeunit 90004 "My MOB Receive Bin Check"
{
    // Checks the bin the user scanned on every receive registration, before the receipt is posted.
    // Because the error is raised during posting, the whole receive call is rolled back and the
    // mobile user sees the message on the device.

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MOB WMS Receive", 'OnPostReceiveOrder_OnHandleRegistrationForWarehouseReceiptLine', '', true, true)]
    local procedure OnPostReceiveOrder_OnHandleRegistrationForWarehouseReceiptLine(var _Registration: Record "MOB WMS Registration"; var _WhseReceiptLine: Record "Warehouse Receipt Line"; var _NewReservationEntry: Record "Reservation Entry")
    var
        BinValidationMgt: Codeunit "My Bin Validation Mgt";
    begin
        // This event fires once per registration, so a partial receipt (several registrations
        // on one line) is checked registration by registration.
        BinValidationMgt.ValidateBinForReceipt(_WhseReceiptLine."Location Code", _Registration.ToBin, _WhseReceiptLine."Item No.");
    end;
}
