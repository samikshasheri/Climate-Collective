import { LightningElement, api } from "lwc";
import ABOUT_IMG from "@salesforce/resourceUrl/mosambi_about_image"; // Static Resource name

export default class MosambiAboutUs extends LightningElement {
    @api title = "About Us";

    // If you want to override from Experience Builder later, keep these as @api
    @api imageAlt = "Mosambi Ecosystem";
    @api imageUrl = ABOUT_IMG;

    lines = [
        "Our community is unique, large, diverse, and vibrant. Our members are committed, passionate, and engaged, Supporting the founders who are at the core of this community are mentors, investors, industry experts, and many other stakeholders. Today, our community is 21,000 members strong and growing."
    ];
}