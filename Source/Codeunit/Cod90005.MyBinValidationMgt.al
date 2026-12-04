codeunit 90005 "My Bin Validation Mgt"
{
    // Business rules for putting received goods into a bin.
    // Kept separate from the event subscriber so the rules can be tested without Mobile WMS.

    procedure ValidateBinForReceipt(_LocationCode: Code[10]; _BinCode: Code[20]; _ItemNo: Code[20])
    var
        Bin: Record Bin;
        Item: Record Item;
    begin
        // Blank bin: nothing to check here. Tasklet / standard BC rules decide if a bin is required.
        if _BinCode = '' then
            exit;

        // Rule 1: the bin must exist at this location
        if not Bin.Get(_LocationCode, _BinCode) then
            Error(BinNotFoundErr, _BinCode, _LocationCode);

        // Rule 2: a bin blocked for inbound movement cannot receive goods
        if (Bin."Block Movement" = Bin."Block Movement"::Inbound) or (Bin."Block Movement" = Bin."Block Movement"::All) then
            Error(BinBlockedErr, _BinCode, _LocationCode);

        // Rule 3: the item's warehouse class must match the bin's warehouse class
        if not Item.Get(_ItemNo) then
            exit;
        if Item."Warehouse Class Code" <> Bin."Warehouse Class Code" then
            Error(WarehouseClassMismatchErr, _ItemNo, Item."Warehouse Class Code", _BinCode, Bin."Warehouse Class Code");
    end;

    var
        BinNotFoundErr: Label 'Bin %1 does not exist at location %2. Scan a valid bin.', Comment = '%1 = bin code, %2 = location code';
        BinBlockedErr: Label 'Bin %1 at location %2 is blocked for inbound movement. Use a different bin.', Comment = '%1 = bin code, %2 = location code';
        WarehouseClassMismatchErr: Label 'Item %1 has warehouse class %2, but bin %3 has warehouse class %4. Use a bin with the matching class.', Comment = '%1 = item no., %2 = item warehouse class, %3 = bin code, %4 = bin warehouse class';
}
