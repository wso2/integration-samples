## What It Does

- Listens for Shopify order webhooks (e.g., `orders/fulfilled` or `orders/paid`)
- Looks up or automatically creates QuickBooks customers based on Shopify buyer data
- Maps Shopify line items to corresponding QuickBooks products
- Creates QuickBooks Invoices with accurate shipping, discounts, and taxes

<details>
<summary>Shopify Setup Guide</summary>

1. Log in to your Shopify account and navigate to **Settings** > **Notifications**.
2. Click on the **Webhooks** section.
3. Copy the key that is shown under 'Your webhooks will be signed with ...'. This should be the `apiSecretKey` configuration.

The following should be done after deploying the integration, and the endpoint URL is available.

1. Log in to your Shopify account and navigate to **Settings** > **Notifications**.
2. Click on the **Webhooks** section and click on **Create webhook**.
3. In the **Create webhook** form, select the following options:
    - **Event**: Select the event that matches `orderStatusTrigger`: **Order payment** for `PAID` (default), **Order fulfillment** for `FULFILLED`, or create one webhook for each for `COMPLETED`.
    - **Format**: Choose **JSON** as the format for the webhook payload.
    - **URL**: Enter the deployed integration's endpoint URL
4. Go back to the Integration Overview page, and click on **Configure Security**. Deselect the **API Key** option and click on **Apply**.
</details>

<details>

<summary>QuickBooks Setup Guide</summary>

1. A QuickBooks Online account
2. OAuth2 credentials:
    - Client ID
    - Client Secret
    - Refresh Token
    - Company ID (Realm ID)
3. Scopes required:
    - `com.intuit.quickbooks.accounting` (Accounting)
4. QuickBooks items for every product the integration syncs. The integration does not create items:
    - Map each Shopify SKU to a QuickBooks item ID in `productMappingJson`, or create an item whose **Name** is exactly the SKU.
    - Create a **Service** item named `Shipping` and one named `Discount`, or set `shippingItemName` and `discountItemName` to items you already have.
5. Set `serviceUrl` to `https://sandbox-quickbooks.api.intuit.com` for a sandbox company or `https://quickbooks.api.intuit.com` for production. Don't add `/v3`; the integration adds it.

This integration uses refresh token flow for auth. [Learn how to set up QuickBooks OAuth](https://developer.intuit.com/app/developer/qbo/docs/develop/authentication-and-authorization/oauth-2.0). For testing, the [OAuth 2.0 Playground](https://developer.intuit.com/app/developer/playground) returns both the refresh token and the Realm ID after you connect your sandbox company.

</details>

<details>

<summary>Additional Configurations</summary>

1. `transactionType`
    - How the QuickBooks transaction is created. Possible values:
        - `INVOICE` (default): an Invoice due 30 days after the order date
        - `SALES_RECEIPT`: an Invoice with no due date. The QuickBooks connector can't create Sales Receipts, so no Sales Receipt is created
2. `orderStatusTrigger`
    - The status of the Shopify order that triggers the sync. Possible values:
        - `PAID` (default): the order's `financial_status` is `paid`
        - `FULFILLED`: the order's `fulfillment_status` is `fulfilled`
        - `COMPLETED`: both
    - Shopify's **Send test notification** order is not paid, so it is skipped with `PAID`. Test with a real order in a development store.

</details>
