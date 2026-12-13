# BSS API string inventory (static evidence)

Input: firmware/efs_out/pss/pssbss/usr/lib/libbssservice.so
Method: strings extraction, unique sorted strings beginning with BSS_.
Result: 805 unique BSS_-prefixed strings. This is a string inventory, not a count of callable functions; it includes command names, events, enum constants, error labels and thread names.

## Group counts

| Prefix group | Unique strings |
|---|---:|
| GAP | 142 |
| AVRCP | 185 |
| A2DP | 76 |
| PBAP | 37 |
| OBEX | 28 |
| SPPCRD | 27 |
| MAP | 26 |
| BTHS | 25 |
| PBFTP | 22 |
| IRMC | 22 |
| HFP | 20 |
| DUN | 10 |
| DIAG | 10 |
| SAP | 11 |
| FBUS | 12 |
| HSPGW | 16 |
| OPP / OPPSERVER / OPPCLIENT | 47 combined |
| Remaining groups | DUNGW, PAN, PANU, NAP, SPP, DID, DISCONNECT, DEVICE, HCI and status/error labels |

## Important command families observed

- GAP: Open/Close, StatusGet, VersionGet, LocalAddressGet, LocalNameSet/Get, ClassOfDeviceSet/Get, AccessibilitySet/Get, SecurityModeSet/Get, ConnectionRoleSet/Get, LinkPolicySet/Get, PasskeySet, SimplePairing*, DeviceSearch, DeviceListGet, DeviceConnect/Disconnect, DeviceTrustSet, ServiceListGet/Query, ServiceConnect/Disconnect, SendHCICommand, DatabaseStore/Delete and ConnectionHistory*.
- A2DP: Connect, Configure, RemoteCapabilitiesGet, Accept/Reject, Start/StartAccept/StartReject, Suspend, Reconfigure*, Reopen*, Disconnect and state events.
- AVRCP: Connect/Disconnect, BrowseConnect/Disconnect, CtSetBrowsedPlayer, CtSetAddressedPlayer, CtGetFolderItems, CtGetItemAttributes, CtPlayItem, CtChangePath, CtSearch, CtAddToNowPlaying, SetAbsoluteVolume, GetMediaInfo, GetPlayStatus, RegisterNotification, SendKeyCmd and player-setting operations.
- HFP/BTHS/HSPGW: Open/Close, Connect/Disconnect, ConnectSCO/DisconnectSCO, Read/Write, RemoteFeaturesGet, ChangeMode and sniff-mode parameters.
- PBAP: Connect, Authenticate, SetPhoneBook, PullPhoneBook, PullvCardEntry, PullvCardListing, Read, Abort and Close.
- MAP: Connect, SetFolder, GetFoldersListing, GetMessagesListing, GetMessage, PushMessage, DeleteMessage, SetMessageStatus, SetNotificationRegistration, UpdateInbox and Read.
- SAP: Connect, Disconnect, Read and Write.
- IRMC/PBFTP/OBEX/OPP: object-exchange connect, pull/push, get/put, abort, read/write and close operations.
- FBUS/SPP/SPPCRD/DUN/DUNGW/PAN/NAP: custom or profile-specific connection, data and gateway operations.

## Audio integration evidence

The BSS service imports PAL audio and media-stream APIs including:
- StarRec_PAL_AudioOut_Write
- StarRec_PAL_Audio_InitImplementation
- MediaStreamOut_Write / MediaStreamOut_Close / MediaStreamOut_Trigger
- MediaStreamIn_Stop

The PSS configuration sets A2DP sink and source connection limits to one each, disables internal SBC encode/decode, specifies external encoder/decoder IDs, and configures AudioSink1/AudioSource1 with STREAM output and explicit buffer sizes. The replacement must therefore integrate with the existing PSS audio/media routing contract; writing decoded PCM to a raw file is not a replacement.

## Replacement implication

A transparent BTstack replacement needs a compatibility service for the BSS GCF command/event surface, or a coordinated rewrite of each dependent PSS client. Replacing only HCI transport or A2DP does not replace the service contract used by PhoneService, MediaService and the io-fs-media BT plugin.
