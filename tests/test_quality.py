import pandas as pd

from olist.quality import check


def make(**over):
    row = {"order_id": "o1", "order_item_id": 1, "price": 10.0, "freight_value": 2.0,
           "order_purchase_timestamp": "2018-01-01", "order_delivered_customer_date": "2018-01-05",
           "customer_unique_id": "u1", "review_score": 5}
    row.update(over)
    return pd.DataFrame([row])


def failing(df):
    r = check(df)
    return set(r.loc[r.failing_rows > 0, "check"])


def test_clean_data_passes():
    assert failing(make()) == set()


def test_detects_bad_rows():
    assert "negative or zero price" in failing(make(price=-1))
    assert "negative freight" in failing(make(freight_value=-1))
    assert "review score outside 1-5" in failing(make(review_score=6))
    assert "delivered before purchase" in failing(make(order_delivered_customer_date="2017-12-01"))
    assert "duplicate (order_id, order_item_id)" in failing(pd.concat([make(), make()]))
